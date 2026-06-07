import Foundation
import SwiftUI
import SwiftData
import Observation

@MainActor
@Observable
final class RecordingViewModel {
    private let speechService: SpeechRecognizerService
    private let aiService: any AIService
    private let imageService: ImageGenerationService
    private let modelContext: ModelContext
    private let errorHandler: ErrorHandler

    // MARK: - Input Mode
    var inputMode: InputMode = .voice

    enum InputMode: String, CaseIterable {
        case voice = "Voice"
        case text = "Text"
        var icon: String { self == .voice ? "mic.fill" : "keyboard.fill" }
    }

    // MARK: - Recording State
    var recordingState: RecordingState = .idle
    var transcript: String = ""
    var textInput: String = ""

    // MARK: - Analysis State
    var analysisResult: DreamAnalysisResult?
    var polishedStory: PolishedStory?
    var imagePrompts: ImageGenerationPrompts?
    var generatedImageData: Data?
    var generatedImage: GeneratedImage?

    // MARK: - Progress Tracking
    var progress: Double = 0
    var pipelineSteps: [PipelineStep] = PipelineStepType.allCases.map { PipelineStep(step: $0) }
    var processingProvider: String = ""

    // MARK: - Saved Dream
    var savedDream: Dream?

    // MARK: - Error
    var showError = false
    var errorMessage: String?

    enum RecordingState {
        case idle, requestingPermission, ready, recording, paused, reviewingTranscript, stopping, processing, completed
    }

    enum StepStatus {
        case pending, running, success, failed, skipped

        var icon: String {
            switch self {
            case .pending: return "circle"
            case .running: return "circle.dotted"
            case .success: return "checkmark.circle.fill"
            case .failed: return "xmark.circle.fill"
            case .skipped: return "minus.circle"
            }
        }
    }

    enum PipelineStepType: String, CaseIterable {
        case transcribe = "Speech to Text"
        case cleanup = "Clean Up Transcript"
        case analyze = "AI Analysis"
        case polish = "Story Polish"
        case prompts = "Image Prompts"
        case image = "Artwork"
        case save = "Save to Journal"

        var icon: String {
            switch self {
            case .transcribe: return "waveform"
            case .cleanup: return "text.badge.checkmark"
            case .analyze: return "brain.head.profile"
            case .polish: return "pencil.and.outline"
            case .prompts: return "sparkles"
            case .image: return "photo.artframe"
            case .save: return "square.and.arrow.down"
            }
        }
    }

    struct PipelineStep {
        let step: PipelineStepType
        var status: StepStatus = .pending
        var detail: String = ""
    }

    init(
        speechService: SpeechRecognizerService,
        aiService: any AIService,
        imageService: ImageGenerationService,
        modelContext: ModelContext,
        errorHandler: ErrorHandler
    ) {
        self.speechService = speechService
        self.aiService = aiService
        self.imageService = imageService
        self.modelContext = modelContext
        self.errorHandler = errorHandler
    }

    // MARK: - Recording Actions

    func requestPermission() async {
        recordingState = .requestingPermission
        let granted = await speechService.requestAuthorization()
        recordingState = granted ? .ready : .idle
        if !granted {
            errorHandler.handle(
                SpeechError.notAuthorized,
                category: .speechRecognition
            )
            showError = true
        }
    }

    func startTextAnalysis() async {
        guard textInput.trimmed.isNotEmpty else {
            errorMessage = "Please type your dream description first."
            return
        }

        // Run cleanup on typed text for consistency (normalizes writing style)
        recordingState = .processing
        let cleaned: String
        do {
            cleaned = try await aiService.cleanupDreamTranscript(transcript: textInput)
            print("✅ [AI] Text input cleanup: \(cleaned.count) chars (was \(textInput.count))")
        } catch {
            print("⚠️ [AI] Text input cleanup failed, using original")
            cleaned = textInput
        }

        transcript = cleaned
        textInput = cleaned
        await processDreamPipeline(transcript: cleaned)
        recordingState = .completed
    }

    func startRecording() async {
        do {
            try await speechService.startRecording()
            recordingState = .recording
        } catch {
            errorHandler.handle(error, category: .speechRecognition)
            showError = true
        }
    }

    func pauseRecording() {
        speechService.pauseRecording()
        recordingState = .paused
    }

    func resumeRecording() {
        speechService.resumeRecording()
        recordingState = .recording
    }

    func stopRecording() async {
        recordingState = .stopping

        do {
            let rawTranscript = try await speechService.stopRecording()
            print("🎙️ [Recording] Raw transcript: \"\(rawTranscript.prefix(100))...\" (\(rawTranscript.count) chars)")

            guard rawTranscript.trimmed.isNotEmpty else {
                errorMessage = "No speech detected. Please try again."
                recordingState = .ready
                return
            }

            // AI Cleanup: correct speech recognition errors BEFORE showing to user
            do {
                transcript = try await aiService.cleanupDreamTranscript(transcript: rawTranscript)
                print("✅ [AI] Pre-review cleanup: \(transcript.count) chars (was \(rawTranscript.count))")
            } catch {
                print("⚠️ [AI] Pre-review cleanup failed, using raw transcript: \(error.localizedDescription)")
                transcript = rawTranscript
            }

            // Show cleaned transcript for user review
            recordingState = .reviewingTranscript
        } catch {
            print("❌ [Recording] stopRecording error: \(error.localizedDescription)")
            errorMessage = error.localizedDescription
            recordingState = .ready
        }
    }

    /// Proceed to AI processing with the (possibly edited) transcript
    func continueToAnalysis() {
        let textToProcess = textInput.isNotEmpty ? textInput : transcript
        textInput = textToProcess  // Sync for consistency
        transcript = textToProcess
        recordingState = .processing
        Task {
            await processDreamPipeline(transcript: textToProcess)
            recordingState = .completed
        }
    }

    /// Go back to recording from the review screen
    func goBackToRecording() {
        recordingState = .ready
        textInput = ""
    }

    // MARK: - AI Pipeline

    private func processDreamPipeline(transcript: String) async {
        pipelineSteps = PipelineStepType.allCases.map { PipelineStep(step: $0) }
        processingProvider = aiService.provider.displayName
        var analysis: DreamAnalysisResult?
        var polished: PolishedStory?
        var prompts: ImageGenerationPrompts?

        // Step 0: Transcription (from iOS Speech Framework)
        setStep(.transcribe, .success, detail: "\(transcript.count) characters recognized")
        progress = 0.05

        // Step 0.5: Clean Up Transcript (already done before user review)
        let cleanedTranscript = transcript
        setStep(.cleanup, .success, detail: "\(cleanedTranscript.count) characters")
        progress = 0.2

        // Step 1: AI Analysis (using cleaned transcript)
        setStep(.analyze, .running)
        progress = 0.3
        do {
            analysis = try await withRetry {
                try await self.aiService.analyzeDream(transcript: cleanedTranscript)
            }
            self.analysisResult = analysis
            setStep(.analyze, .success, detail: "Title: \(analysis?.title ?? "")")
            print("✅ [AI] Analysis: \(analysis?.title ?? "?")")
        } catch {
            setStep(.analyze, .failed, detail: error.localizedDescription)
            print("❌ [AI] Analysis failed: \(error.localizedDescription)")
        }
        progress = 0.5

        // Step 2: Polish (using cleaned transcript)
        if let analysis = analysis {
            setStep(.polish, .running)
            progress = 0.6
            do {
                polished = try await withRetry {
                    try await self.aiService.polishDream(transcript: cleanedTranscript, analysis: analysis)
                }
                self.polishedStory = polished
                setStep(.polish, .success, detail: "\(polished?.wordCount ?? 0) words")
                print("✅ [AI] Polish: \(polished?.wordCount ?? 0) words")
            } catch {
                setStep(.polish, .failed, detail: error.localizedDescription)
                print("❌ [AI] Polish failed: \(error.localizedDescription)")
            }
        } else {
            setStep(.polish, .skipped, detail: "Analysis required")
            setStep(.prompts, .skipped, detail: "Polish required")
            setStep(.image, .skipped, detail: "Prompts required")
        }
        progress = 0.7

        // Step 3: Prompts
        if let analysis = analysis, let polished = polished {
            setStep(.prompts, .running)
            progress = 0.75
            do {
                prompts = try await withRetry {
                    try await self.aiService.generateImagePrompts(dream: analysis, story: polished, style: .dreamlike)
                }
                self.imagePrompts = prompts
                setStep(.prompts, .success, detail: "DALL-E + MJ + SD + Flux")
                print("✅ [AI] Prompts generated")
            } catch {
                setStep(.prompts, .failed, detail: error.localizedDescription)
                print("❌ [AI] Prompts failed: \(error.localizedDescription)")
            }
        }
        progress = 0.8

        // Step 4: Image
        if let prompts = prompts {
            setStep(.image, .running)
            progress = 0.85
            if aiService.provider.supportsImageGeneration {
                if imageService.isServiceAvailable(.dalle, aiProvider: aiService.provider) {
                    do {
                        let img = try await imageService.generateImage(
                            prompt: prompts.dallePrompt, negativePrompt: prompts.universalNegativePrompt,
                            style: .dreamlike, serviceType: .dalle, aiProvider: aiService.provider
                        )
                        self.generatedImage = img
                        self.generatedImageData = img.imageData
                        setStep(.image, .success, detail: "Dream illustration created")
                        print("✅ [AI] Image generated")
                    } catch {
                        setStep(.image, .failed, detail: error.localizedDescription)
                        print("❌ [AI] Image failed: \(error.localizedDescription)")
                    }
                } else {
                    setStep(.image, .skipped, detail: "API key not configured")
                }
            } else {
                setStep(.image, .skipped, detail: "\(aiService.provider.displayName) does not support images")
            }
        }

        // Step 5: Save
        setStep(.save, .running)
        progress = 0.95
        do {
            try saveDream(
                transcript: transcript,  // Cleaned transcript stored as the "original"
                cleanedTranscript: cleanedTranscript,
                analysis: analysis,
                polished: polished,
                prompts: prompts
            )
            setStep(.save, .success, detail: "ID: \(savedDream?.id.uuidString.prefix(8) ?? "?")...")
            print("✅ [DB] Saved: \(savedDream?.title ?? "?")")
        } catch {
            setStep(.save, .failed, detail: error.localizedDescription)
            errorMessage = "Save failed: \(error.localizedDescription)"
            print("❌ [DB] Save failed: \(error)")
        }
        progress = 1.0
    }

    private func setStep(_ step: PipelineStepType, _ status: StepStatus, detail: String = "") {
        if let idx = pipelineSteps.firstIndex(where: { $0.step == step }) {
            pipelineSteps[idx].status = status
            pipelineSteps[idx].detail = detail
        }
    }

    // MARK: - Save Dream

    private func saveDream(
        transcript: String,
        cleanedTranscript: String,
        analysis: DreamAnalysisResult?,
        polished: PolishedStory?,
        prompts: ImageGenerationPrompts?
    ) throws {
        let dream = Dream(
            id: UUID(),
            createdAt: Date(),
            updatedAt: Date(),
            rawTranscript: transcript,
            cleanedTranscript: cleanedTranscript,
            polishedStory: polished?.polishedText ?? transcript,
            title: analysis?.title ?? "Untitled Dream",
            storySummary: analysis?.storySummary ?? "A dream recorded on \(Date().shortDreamFormat)",
            sceneDescriptions: analysis?.sceneDescriptions ?? [],
            imagePrompt: prompts?.dallePrompt ?? "",
            negativePrompt: prompts?.universalNegativePrompt ?? "",
            imageData: generatedImageData,
            characterNames: analysis?.characters.map(\.name) ?? [],
            characterRoles: analysis?.characters.map(\.role) ?? [],
            locationNames: analysis?.locations.map(\.name) ?? [],
            objectNames: analysis?.objects.map(\.name) ?? [],
            emotionNames: analysis?.emotions.map(\.name) ?? [],
            themes: analysis?.themes ?? [],
            dreamType: analysis?.dreamType ?? "other",
            aiProvider: analysis != nil ? aiService.provider.displayName : "",
            isFavorite: false,
            analysisStatus: .completed
        )

        modelContext.insert(dream)
        try modelContext.save()
        self.savedDream = dream
    }

    // MARK: - Regenerate Image

    func regenerateImage(serviceType: ImageGenerationServiceType = .dalle, style: ImageStyle = .dreamlike) async {
        guard let prompts = imagePrompts else { return }
        do {
            let image = try await imageService.generateImage(
                prompt: prompts.prompt(for: serviceType),
                negativePrompt: prompts.universalNegativePrompt,
                style: style, serviceType: serviceType,
                aiProvider: aiService.provider
            )
            self.generatedImage = image
            self.generatedImageData = image.imageData
            if let dream = savedDream {
                dream.imageData = image.imageData
                try? modelContext.save()
            }
        } catch {
            errorHandler.handle(error, category: .imageGeneration)
            showError = true
        }
    }

    // MARK: - Reset

    func reset() {
        recordingState = .idle
        transcript = ""
        textInput = ""
        analysisResult = nil
        polishedStory = nil
        imagePrompts = nil
        generatedImageData = nil
        generatedImage = nil
        savedDream = nil
        pipelineSteps = PipelineStepType.allCases.map { PipelineStep(step: $0) }
        progress = 0
    }
}
