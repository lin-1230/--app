import Foundation

/// OpenAI implementation of the AIService protocol
final class OpenAIService: AIService, @unchecked Sendable {
    let provider: AIProvider
    private let networkClient: NetworkClient
    private let keychainManager: KeychainManager
    private let decoder: JSONDecoder

    init(provider: AIProvider, networkClient: NetworkClient, keychainManager: KeychainManager) {
        self.provider = provider
        self.networkClient = networkClient
        self.keychainManager = keychainManager
        self.decoder = JSONDecoder()
        self.decoder.keyDecodingStrategy = .convertFromSnakeCase
    }

    // MARK: - Dream Transcript Cleanup

    func cleanupDreamTranscript(transcript: String) async throws -> String {
        let messages = [
            ChatMessage(role: "system", content: DreamCleanupPrompt.systemPrompt),
            ChatMessage(role: "user", content: DreamCleanupPrompt.userPrompt(transcript: transcript))
        ]

        let response = try await networkClient.chatCompletion(
            provider: self.provider,
            messages: messages,
            responseFormat: .text,
            maxTokens: 2048,
            temperature: 0.3  // Low temperature for accurate correction
        )

        guard let content = response.choices.first?.message.content else {
            throw APIError.invalidResponse
        }

        return content.trimmed
    }

    // MARK: - Dream Analysis

    func analyzeDream(transcript: String) async throws -> DreamAnalysisResult {
        let messages = [
            ChatMessage(role: "system", content: DreamAnalysisPrompt.systemPrompt),
            ChatMessage(role: "user", content: DreamAnalysisPrompt.userPrompt(transcript: transcript))
        ]

        let response = try await withRetry {
            try await self.networkClient.chatCompletion(
                provider: self.provider,
                messages: messages,
                responseFormat: .json,
                maxTokens: 4096,
                temperature: 0.7
            )
        }

        guard let content = response.choices.first?.message.content else {
            throw APIError.invalidResponse
        }

        // Extract JSON from response (handle potential markdown wrapping)
        let jsonString = Self.extractJSON(from: content)
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw APIError.decodingError(NSError(domain: "DreamAnalysis", code: -1))
        }

        do {
            return try decoder.decode(DreamAnalysisResult.self, from: jsonData)
        } catch {
            print("JSON parsing error: \(error)")
            print("Raw content: \(content)")
            throw APIError.decodingError(error)
        }
    }

    // MARK: - Dream Polishing

    func polishDream(
        transcript: String,
        analysis: DreamAnalysisResult
    ) async throws -> PolishedStory {
        let messages = [
            ChatMessage(role: "system", content: DreamPolishPrompt.systemPrompt),
            ChatMessage(role: "user", content: DreamPolishPrompt.userPrompt(
                transcript: transcript,
                analysis: analysis
            ))
        ]

        let response = try await withRetry {
            try await self.networkClient.chatCompletion(
                provider: self.provider,
                messages: messages,
                responseFormat: .text,
                maxTokens: 4096,
                temperature: 0.8
            )
        }

        guard let content = response.choices.first?.message.content else {
            throw APIError.invalidResponse
        }

        return PolishedStory(
            polishedText: content.trimmed,
            wordCount: content.wordCount
        )
    }

    // MARK: - Image Prompt Generation

    func generateImagePrompts(
        dream: DreamAnalysisResult,
        story: PolishedStory,
        style: ImageStyle
    ) async throws -> ImageGenerationPrompts {
        let messages = [
            ChatMessage(role: "system", content: ImagePromptGenerator.systemPrompt),
            ChatMessage(role: "user", content: ImagePromptGenerator.userPrompt(
                title: dream.title,
                storySummary: dream.storySummary,
                sceneDescriptions: dream.sceneDescriptions,
                emotions: dream.emotions.map(\.name),
                locations: dream.locations.map(\.name),
                characters: dream.characters.map(\.name),
                dreamType: dream.dreamType,
                style: style
            ))
        ]

        let response = try await withRetry {
            try await self.networkClient.chatCompletion(
                provider: self.provider,
                messages: messages,
                responseFormat: .json,
                maxTokens: 2048,
                temperature: 0.7
            )
        }

        guard let content = response.choices.first?.message.content else {
            throw APIError.invalidResponse
        }

        let jsonString = Self.extractJSON(from: content)
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw APIError.decodingError(NSError(domain: "ImagePrompts", code: -1))
        }

        do {
            return try decoder.decode(ImageGenerationPrompts.self, from: jsonData)
        } catch {
            throw APIError.decodingError(error)
        }
    }

    // MARK: - Universe Insights

    func generateUniverseInsights(
        recurringElements: UniverseRecurringData
    ) async throws -> String {
        let messages = [
            ChatMessage(role: "system", content: UniverseInsightPrompt.systemPrompt),
            ChatMessage(role: "user", content: UniverseInsightPrompt.userPrompt(data: recurringElements))
        ]

        let response = try await withRetry {
            try await self.networkClient.chatCompletion(
                provider: self.provider,
                messages: messages,
                responseFormat: .text,
                maxTokens: 2048,
                temperature: 0.8
            )
        }

        guard let content = response.choices.first?.message.content else {
            throw APIError.invalidResponse
        }

        return content.trimmed
    }

    // MARK: - Helpers

    /// Extract JSON string from potentially markdown-wrapped AI response
    static func extractJSON(from text: String) -> String {
        // Try to find JSON block
        if let jsonStart = text.firstIndex(of: "{"),
           let jsonEnd = text.lastIndex(of: "}") {
            return String(text[jsonStart...jsonEnd])
        }
        return text
    }
}
