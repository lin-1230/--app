import Foundation

/// Anthropic Claude implementation of the AIService protocol
final class AnthropicService: AIService, @unchecked Sendable {
    let provider: AIProvider
    private let networkClient: NetworkClient
    private let keychainManager: KeychainManager
    private let decoder: JSONDecoder
    private let apiVersion = "2023-06-01"

    init(provider: AIProvider = .anthropic, networkClient: NetworkClient, keychainManager: KeychainManager) {
        self.provider = provider
        self.networkClient = networkClient
        self.keychainManager = keychainManager
        self.decoder = JSONDecoder()
        self.decoder.keyDecodingStrategy = .convertFromSnakeCase
    }

    // MARK: - Dream Transcript Cleanup

    func cleanupDreamTranscript(transcript: String) async throws -> String {
        let userContent = DreamCleanupPrompt.userPrompt(transcript: transcript)
        let messages = [
            AnthropicMessage(role: "user", content: [.text(userContent)])
        ]

        return try await makeAnthropicRequest(
            messages: messages,
            maxTokens: 2048,
            temperature: 0.3,  // Low temperature for accurate correction
            systemPrompt: DreamCleanupPrompt.systemPrompt
        ).trimmed
    }

    // MARK: - Dream Analysis

    func analyzeDream(transcript: String) async throws -> DreamAnalysisResult {
        let messages = [
            AnthropicMessage(role: "user", content: [
                .text(DreamAnalysisPrompt.systemPrompt + "\n\n" + DreamAnalysisPrompt.userPrompt(transcript: transcript))
            ])
        ]

        let response = try await makeAnthropicRequest(
            messages: messages,
            maxTokens: 4096,
            temperature: 0.7,
            systemPrompt: "You are a professional dream analyst. Return ONLY valid JSON, no markdown, no explanation."
        )

        let jsonString = OpenAIService.extractJSON(from: response)
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw APIError.invalidResponse
        }

        return try decoder.decode(DreamAnalysisResult.self, from: jsonData)
    }

    // MARK: - Dream Polishing

    func polishDream(transcript: String, analysis: DreamAnalysisResult) async throws -> PolishedStory {
        let userContent = DreamPolishPrompt.userPrompt(transcript: transcript, analysis: analysis)
        let messages = [
            AnthropicMessage(role: "user", content: [.text(userContent)])
        ]

        let response = try await makeAnthropicRequest(
            messages: messages,
            maxTokens: 4096,
            temperature: 0.8,
            systemPrompt: DreamPolishPrompt.systemPrompt
        )

        return PolishedStory(
            polishedText: response.trimmed,
            wordCount: response.wordCount
        )
    }

    // MARK: - Image Prompt Generation

    func generateImagePrompts(
        dream: DreamAnalysisResult,
        story: PolishedStory,
        style: ImageStyle
    ) async throws -> ImageGenerationPrompts {
        let userContent = ImagePromptGenerator.userPrompt(
            title: dream.title,
            storySummary: dream.storySummary,
            sceneDescriptions: dream.sceneDescriptions,
            emotions: dream.emotions.map(\.name),
            locations: dream.locations.map(\.name),
            characters: dream.characters.map(\.name),
            dreamType: dream.dreamType,
            style: style
        )

        let messages = [
            AnthropicMessage(role: "user", content: [.text(userContent)])
        ]

        let response = try await makeAnthropicRequest(
            messages: messages,
            maxTokens: 2048,
            temperature: 0.7,
            systemPrompt: ImagePromptGenerator.systemPrompt
        )

        let jsonString = OpenAIService.extractJSON(from: response)
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw APIError.invalidResponse
        }

        return try decoder.decode(ImageGenerationPrompts.self, from: jsonData)
    }

    // MARK: - Universe Insights

    func generateUniverseInsights(recurringElements: UniverseRecurringData) async throws -> String {
        let userContent = UniverseInsightPrompt.userPrompt(data: recurringElements)
        let messages = [
            AnthropicMessage(role: "user", content: [.text(userContent)])
        ]

        return try await makeAnthropicRequest(
            messages: messages,
            maxTokens: 2048,
            temperature: 0.8,
            systemPrompt: UniverseInsightPrompt.systemPrompt
        )
    }

    // MARK: - Anthropic API Request

    private func makeAnthropicRequest(
        messages: [AnthropicMessage],
        maxTokens: Int,
        temperature: Double,
        systemPrompt: String? = nil
    ) async throws -> String {
        let apiKey = try keychainManager.getAPIKey(for: .anthropic)
        let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue(apiVersion, forHTTPHeaderField: "anthropic-version")
        request.timeoutInterval = 120

        var body: [String: Any] = [
            "model": "claude-sonnet-4-6",
            "max_tokens": maxTokens,
            "temperature": temperature,
            "messages": messages.map { $0.dictionary }
        ]

        if let systemPrompt = systemPrompt {
            body["system"] = systemPrompt
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200...299:
            break
        case 401:
            throw APIError.unauthorized
        case 429:
            let retryAfter = httpResponse.value(forHTTPHeaderField: "Retry-After")
                .flatMap(TimeInterval.init)
            throw APIError.rateLimited(retryAfter: retryAfter)
        case 500...599:
            throw APIError.serverError
        default:
            throw APIError.httpError(statusCode: httpResponse.statusCode, message: nil)
        }

        let anthropicResponse = try decoder.decode(AnthropicResponse.self, from: data)

        // Extract text from the first content block
        guard let firstContent = anthropicResponse.content.first,
              let text = firstContent.text else {
            throw APIError.invalidResponse
        }

        return text
    }
}

// MARK: - Anthropic API Types

private struct AnthropicMessage {
    let role: String
    let content: [AnthropicContent]

    enum AnthropicContent {
        case text(String)
        case image(mediaType: String, base64Data: String)

        var dictionary: [String: Any] {
            switch self {
            case .text(let text):
                return ["type": "text", "text": text]
            case .image(let mediaType, let base64Data):
                return [
                    "type": "image",
                    "source": [
                        "type": "base64",
                        "media_type": mediaType,
                        "data": base64Data
                    ]
                ]
            }
        }
    }

    var dictionary: [String: Any] {
        ["role": role, "content": content.map { $0.dictionary }]
    }
}

private struct AnthropicResponse: Decodable {
    let id: String
    let content: [ContentBlock]
    let usage: Usage?

    struct Usage: Decodable {
        let inputTokens: Int?
        let outputTokens: Int?
    }

    struct ContentBlock: Decodable {
        let type: String
        let text: String?
    }
}
