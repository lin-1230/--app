import Foundation

/// Factory for creating AI service instances based on provider selection
enum AIServiceFactory {
    static func makeService(
        provider: AIProvider,
        networkClient: NetworkClient,
        keychainManager: KeychainManager
    ) -> any AIService {
        switch provider {
        case .openAI:
            return OpenAIService(
                provider: provider,
                networkClient: networkClient,
                keychainManager: keychainManager
            )
        case .anthropic:
            return AnthropicService(
                provider: provider,
                networkClient: networkClient,
                keychainManager: keychainManager
            )
        case .gemini:
            return OpenAIService(
                provider: provider,
                networkClient: networkClient,
                keychainManager: keychainManager
            )
        case .deepseek:
            // DeepSeek uses OpenAI-compatible API
            return OpenAIService(
                provider: provider,
                networkClient: networkClient,
                keychainManager: keychainManager
            )
        }
    }
}
