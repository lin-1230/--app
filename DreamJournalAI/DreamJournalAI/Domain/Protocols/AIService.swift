import Foundation

// MARK: - AI Service Protocol

protocol AIService: Sendable {
    /// Clean up raw speech-to-text transcript — fixes homophone errors,
    /// reconstructs fragmented sentences, and produces coherent dream narrative.
    /// Designed for recordings made right after waking up when speech may be unclear.
    func cleanupDreamTranscript(transcript: String) async throws -> String

    /// Analyze raw dream transcript → structured JSON extraction
    func analyzeDream(transcript: String) async throws -> DreamAnalysisResult

    /// Polish dream into a literary story (500-1500 words)
    func polishDream(transcript: String, analysis: DreamAnalysisResult) async throws -> PolishedStory

    /// Generate image generation prompts for multiple platforms
    func generateImagePrompts(
        dream: DreamAnalysisResult,
        story: PolishedStory,
        style: ImageStyle
    ) async throws -> ImageGenerationPrompts

    /// Generate dream universe insights from recurring elements
    func generateUniverseInsights(
        recurringElements: UniverseRecurringData
    ) async throws -> String

    /// The AI provider identifier
    var provider: AIProvider { get }
}

// MARK: - AI Provider Enum

enum AIProvider: String, Codable, CaseIterable, Sendable {
    case openAI = "OpenAI"
    case anthropic = "Anthropic"
    case gemini = "Google Gemini"
    case deepseek = "DeepSeek"

    var displayName: String { rawValue }

    var defaultModel: String {
        switch self {
        case .openAI: return "gpt-4o"
        case .anthropic: return "claude-sonnet-4-6"
        case .gemini: return "gemini-2.5-pro"
        case .deepseek: return "deepseek-chat"
        }
    }

    var imageModel: String {
        switch self {
        case .openAI: return "dall-e-3"
        case .anthropic: return "claude-image"
        case .gemini: return "imagen-3"
        case .deepseek: return "" // DeepSeek does not support image generation
        }
    }

    var supportsImageGeneration: Bool {
        self != .deepseek
    }

    var chatEndpoint: URL {
        switch self {
        case .openAI:
            return URL(string: "https://api.openai.com/v1/chat/completions")!
        case .anthropic:
            return URL(string: "https://api.anthropic.com/v1/messages")!
        case .gemini:
            return URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(defaultModel):generateContent")!
        case .deepseek:
            return URL(string: "https://api.deepseek.com/v1/chat/completions")!
        }
    }

    var imageEndpoint: URL {
        switch self {
        case .openAI:
            return URL(string: "https://api.openai.com/v1/images/generations")!
        case .anthropic:
            return URL(string: "https://api.anthropic.com/v1/images/generations")!
        case .gemini:
            return URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(imageModel):predict")!
        case .deepseek:
            return URL(string: "https://api.deepseek.com/v1/chat/completions")! // fallback
        }
    }

    var icon: String {
        switch self {
        case .openAI: return "brain.head.profile"
        case .anthropic: return "cpu"
        case .gemini: return "sparkles"
        case .deepseek: return "chart.bar.doc.horizontal.fill"
        }
    }
}

// MARK: - Universe Recurring Data

struct UniverseRecurringData: Codable, Sendable {
    let characterFrequency: [String: Int]
    let locationFrequency: [String: Int]
    let themeFrequency: [String: Int]
    let emotionFrequency: [String: Int]
    let totalDreams: Int
    let dateRange: String
}
