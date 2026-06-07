import Foundation

/// Configurable HTTP client for AI API calls
final class NetworkClient: Sendable {
    private let session: URLSession
    private let keychainManager: KeychainManager
    private let networkMonitor: NetworkMonitor
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    init(
        keychainManager: KeychainManager,
        networkMonitor: NetworkMonitor,
        timeoutInterval: TimeInterval = 120
    ) {
        self.keychainManager = keychainManager
        self.networkMonitor = networkMonitor

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = timeoutInterval
        config.timeoutIntervalForResource = timeoutInterval * 2
        config.waitsForConnectivity = true
        self.session = URLSession(configuration: config)

        self.decoder = JSONDecoder()
        self.decoder.keyDecodingStrategy = .convertFromSnakeCase

        self.encoder = JSONEncoder()
        self.encoder.keyEncodingStrategy = .convertToSnakeCase
    }

    // MARK: - OpenAI-Compatible Chat API

    func chatCompletion(
        provider: AIProvider,
        messages: [ChatMessage],
        responseFormat: ResponseFormat? = nil,
        maxTokens: Int = 4096,
        temperature: Double = 0.7
    ) async throws -> ChatCompletionResponse {
        guard networkMonitor.isConnected else {
            throw APIError.networkUnavailable
        }

        let apiKey = try keychainManager.getAPIKey(for: provider)
        let endpoint = provider.chatEndpoint

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 120

        var body: [String: Any] = [
            "model": provider.defaultModel,
            "messages": messages.map { $0.dictionary },
            "max_tokens": maxTokens,
            "temperature": temperature
        ]

        if let format = responseFormat {
            body["response_format"] = format.dictionary
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        try validateResponse(response, data: data)

        do {
            return try decoder.decode(ChatCompletionResponse.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }

    // MARK: - Image Generation

    func generateImage(
        provider: AIProvider,
        prompt: String,
        negativePrompt: String? = nil,
        size: ImageSize = .square1024
    ) async throws -> ImageGenerationResponse {
        guard networkMonitor.isConnected else {
            throw APIError.networkUnavailable
        }

        let apiKey = try keychainManager.getAPIKey(for: provider)
        let endpoint = provider.imageEndpoint

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 180

        let body: [String: Any] = [
            "model": provider.imageModel,
            "prompt": prompt,
            "n": 1,
            "size": size.rawValue,
            "response_format": "b64_json"
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        try validateResponse(response, data: data)

        do {
            return try decoder.decode(ImageGenerationResponse.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }

    // MARK: - Generic Request

    func performRequest<T: Decodable>(_ request: URLRequest) async throws -> T {
        guard networkMonitor.isConnected else {
            throw APIError.networkUnavailable
        }

        let (data, response) = try await session.data(for: request)
        try validateResponse(response, data: data)

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }

    // MARK: - Helpers

    private func validateResponse(_ response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200...299:
            return
        case 401:
            throw APIError.unauthorized
        case 429:
            let retryAfter = httpResponse.value(forHTTPHeaderField: "Retry-After")
                .flatMap(TimeInterval.init)
            throw APIError.rateLimited(retryAfter: retryAfter)
        case 500...599:
            throw APIError.serverError
        default:
            let message = try? JSONDecoder().decode(ErrorResponse.self, from: data).error.message
            throw APIError.httpError(statusCode: httpResponse.statusCode, message: message)
        }
    }
}

// MARK: - Supporting Types

struct ChatMessage: Sendable {
    let role: String  // "system", "user", "assistant"
    let content: String

    var dictionary: [String: Any] {
        ["role": role, "content": content]
    }
}

struct ResponseFormat: Sendable {
    let type: String  // "json_object" or "text"

    var dictionary: [String: Any] {
        ["type": type]
    }

    static let json = ResponseFormat(type: "json_object")
    static let text = ResponseFormat(type: "text")
}

struct ChatCompletionResponse: Decodable {
    let id: String
    let choices: [Choice]
    let usage: Usage?

    struct Choice: Decodable {
        let message: ChoiceMessage
        let finishReason: String?

        struct ChoiceMessage: Decodable {
            let content: String
        }
    }

    struct Usage: Decodable {
        let promptTokens: Int
        let completionTokens: Int
        let totalTokens: Int
    }
}

struct ImageGenerationResponse: Decodable {
    let data: [ImageData]

    struct ImageData: Decodable {
        let b64Json: String?
        let url: String?
    }

    var base64Image: String? {
        data.first?.b64Json
    }

    var imageURL: String? {
        data.first?.url
    }
}

struct ErrorResponse: Decodable {
    let error: ErrorDetail

    struct ErrorDetail: Decodable {
        let message: String
        let type: String?
        let code: String?
    }
}

enum ImageSize: String, CaseIterable {
    case square1024 = "1024x1024"
    case square1792 = "1792x1792"
    case portrait1024 = "1024x1792"
    case landscape1792 = "1792x1024"
}
