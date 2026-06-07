import Foundation
import UIKit

/// DALL-E / OpenAI image generation service
final class ImageGenerationService: @unchecked Sendable {
    private let networkClient: NetworkClient
    private let keychainManager: KeychainManager

    init(networkClient: NetworkClient, keychainManager: KeychainManager) {
        self.networkClient = networkClient
        self.keychainManager = keychainManager
    }

    func generateImage(
        prompt: String,
        negativePrompt: String = "",
        style: ImageStyle = .dreamlike,
        serviceType: ImageGenerationServiceType = .dalle,
        size: ImageSize = .square1024,
        aiProvider: AIProvider = .openAI
    ) async throws -> GeneratedImage {
        // Append style modifier for DALL-E
        let fullPrompt = serviceType == .dalle
            ? "\(style.dallePromptModifier). Scene: \(prompt)"
            : prompt

        let provider = aiProvider.supportsImageGeneration ? aiProvider : .openAI

        let response = try await withRetry(policy: .aggressive) {
            try await self.networkClient.generateImage(
                provider: provider,
                prompt: fullPrompt,
                negativePrompt: negativePrompt.isEmpty ? nil : negativePrompt,
                size: size
            )
        }

        // Decode base64 image or download from URL
        let imageData: Data
        if let base64 = response.base64Image,
           let data = Data(base64Encoded: base64) {
            imageData = data
        } else if let urlString = response.imageURL,
                  let url = URL(string: urlString) {
            let (data, _) = try await URLSession.shared.data(from: url)
            imageData = data
        } else {
            throw APIError.invalidResponse
        }

        return GeneratedImage(
            imageData: imageData,
            prompt: fullPrompt,
            serviceType: serviceType
        )
    }

    func isServiceAvailable(_ serviceType: ImageGenerationServiceType, aiProvider: AIProvider = .openAI) -> Bool {
        let provider = aiProvider.supportsImageGeneration ? aiProvider : .openAI
        switch serviceType {
        case .dalle:
            return keychainManager.hasAPIKey(for: provider)
        case .midjourney, .stableDiffusion, .flux:
            return false
        }
    }
}

// MARK: - Photo Library Helpers

extension ImageGenerationService {
    /// Save generated image to photo library
    static func saveToPhotoLibrary(imageData: Data) async throws {
        guard let image = UIImage(data: imageData) else {
            throw NSError(domain: "ImageGeneration", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "Failed to create image from data"])
        }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            continuation.resume()
        }
    }
}
