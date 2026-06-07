import Foundation
import SwiftUI
import SwiftData
import Observation

@MainActor
@Observable
final class DreamDetailViewModel {
    let dream: Dream
    private let aiService: any AIService
    private let imageService: ImageGenerationService
    private let modelContext: ModelContext
    private let errorHandler: ErrorHandler

    var isGeneratingImage = false
    var generatedImage: GeneratedImage?
    var showError = false

    // Editable state for polish/regenerate
    var isPolishing = false
    var isAnalyzing = false

    init(
        dream: Dream,
        aiService: any AIService,
        imageService: ImageGenerationService,
        modelContext: ModelContext,
        errorHandler: ErrorHandler = ErrorHandler()
    ) {
        self.dream = dream
        self.aiService = aiService
        self.imageService = imageService
        self.modelContext = modelContext
        self.errorHandler = errorHandler
    }

    func generateImage(prompt: String, negativePrompt: String, style: ImageStyle = .dreamlike) async {
        isGeneratingImage = true
        defer { isGeneratingImage = false }

        do {
            let image = try await imageService.generateImage(
                prompt: prompt,
                negativePrompt: negativePrompt,
                style: style,
                serviceType: .dalle,
                aiProvider: aiService.provider
            )
            generatedImage = image

            // Save to dream
            dream.imageData = image.imageData
            dream.analysisStatus = .completed
            dream.updatedAt = Date()
            try modelContext.save()

            HapticManager.success()
        } catch {
            errorHandler.handle(error, category: .imageGeneration)
            showError = true
        }
    }

    func saveImageToPhotos() async {
        guard let imageData = generatedImage?.imageData ?? dream.imageData else { return }
        do {
            try await ImageGenerationService.saveToPhotoLibrary(imageData: imageData)
            HapticManager.success()
        } catch {
            errorHandler.handle(error, category: .imageGeneration)
            showError = true
        }
    }

    func shareImage() {
        // Handled by ShareLink in the view
    }

    func toggleFavorite() {
        dream.isFavorite.toggle()
        dream.updatedAt = Date()
        try? modelContext.save()
        HapticManager.lightTap()
    }
}
