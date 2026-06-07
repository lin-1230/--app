import Foundation

// MARK: - AI Dream Analysis Result

struct DreamAnalysisResult: Codable, Sendable {
    let title: String
    let characters: [DreamCharacter]
    let locations: [DreamLocation]
    let objects: [DreamObject]
    let emotions: [DreamEmotion]
    let themes: [String]
    let storySummary: String
    let sceneDescriptions: [String]
    let dreamType: String

    struct DreamCharacter: Codable, Sendable {
        let name: String
        let role: String
        let description: String
    }

    struct DreamLocation: Codable, Sendable {
        let name: String
        let type: String
        let description: String
    }

    struct DreamObject: Codable, Sendable {
        let name: String
        let significance: String
    }

    struct DreamEmotion: Codable, Sendable {
        let name: String
        let intensity: Int
    }
}

// MARK: - Polished Story

struct PolishedStory: Codable, Sendable {
    let polishedText: String
    let wordCount: Int
}

// MARK: - Image Generation Prompts

struct ImageGenerationPrompts: Codable, Sendable {
    let dallePrompt: String
    let midjourneyPrompt: String
    let stableDiffusionPrompt: String
    let fluxPrompt: String
    let universalNegativePrompt: String

    func prompt(for service: ImageGenerationServiceType) -> String {
        switch service {
        case .dalle: return dallePrompt
        case .midjourney: return midjourneyPrompt
        case .stableDiffusion: return stableDiffusionPrompt
        case .flux: return fluxPrompt
        }
    }
}

enum ImageGenerationServiceType: String, CaseIterable {
    case dalle = "DALL-E"
    case midjourney = "Midjourney"
    case stableDiffusion = "Stable Diffusion"
    case flux = "Flux"
}

// MARK: - Generated Image

struct GeneratedImage: Sendable {
    let imageData: Data
    let prompt: String
    let serviceType: ImageGenerationServiceType
}

// MARK: - Image Style Options

enum ImageStyle: String, CaseIterable, Codable {
    case dreamlike = "Dreamlike Fantasy"
    case watercolor = "Watercolor"
    case oilPainting = "Oil Painting"
    case anime = "Anime"
    case photorealism = "Photorealism"
    case surreal = "Surreal"
    case sketch = "Pencil Sketch"
    case digital = "Digital Art"

    var dallePromptModifier: String {
        switch self {
        case .dreamlike: return "dreamlike fantasy art style, ethereal, soft lighting"
        case .watercolor: return "watercolor painting style, soft edges, flowing colors"
        case .oilPainting: return "oil painting style, rich textures, classical composition"
        case .anime: return "anime art style, Studio Ghibli inspired, clean lines"
        case .photorealism: return "photorealistic, hyperdetailed, 8K, natural lighting"
        case .surreal: return "surrealist art style, Salvador Dali inspired, dream logic"
        case .sketch: return "pencil sketch style, detailed linework, monochromatic"
        case .digital: return "digital art style, trending on ArtStation, vibrant colors"
        }
    }
}
