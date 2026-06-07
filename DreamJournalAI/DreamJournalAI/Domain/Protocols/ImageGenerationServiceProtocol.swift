import Foundation

/// Protocol for image generation services (DALL-E, Midjourney, etc.)
protocol ImageGenerationServiceProtocol {
    /// Generate an image from a text prompt
    func generateImage(
        prompt: String,
        negativePrompt: String,
        style: ImageStyle,
        serviceType: ImageGenerationServiceType
    ) async throws -> GeneratedImage

    /// Check if a particular service is available (has API key configured)
    func isServiceAvailable(_ serviceType: ImageGenerationServiceType) -> Bool
}
