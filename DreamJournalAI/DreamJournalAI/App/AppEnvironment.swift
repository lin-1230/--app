import SwiftUI
import SwiftData

/// Dependency injection container. Injected into the SwiftUI environment.
@MainActor
@Observable
final class AppEnvironment {
    let modelContainer: ModelContainer
    let networkClient: NetworkClient
    let keychainManager: KeychainManager
    let networkMonitor: NetworkMonitor

    // Services are created lazily or on-demand via factory methods
    private(set) var currentAIProvider: AIProvider

    init() {
        // Initialize ModelContainer for SwiftData
        do {
            self.modelContainer = try ModelContainer.setup()
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }

        self.keychainManager = KeychainManager()
        self.networkMonitor = NetworkMonitor()
        self.networkClient = NetworkClient(
            keychainManager: keychainManager,
            networkMonitor: networkMonitor
        )

        // Load saved provider preference, default to OpenAI
        if let savedProvider = UserDefaults.standard.string(forKey: "ai_provider"),
           let provider = AIProvider(rawValue: savedProvider) {
            self.currentAIProvider = provider
            self.selectedSettingsProvider = provider
        } else {
            self.currentAIProvider = .openAI
            self.selectedSettingsProvider = .openAI
        }

        // Load saved API key
        self.savedSettingsKey = (try? keychainManager.getAPIKey(for: selectedSettingsProvider)) ?? ""

        // Listen for recording trigger from AppIntents / Siri Shortcuts
        NotificationCenter.default.addObserver(
            forName: .startRecordingNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.shouldStartRecording = true
        }
    }

    func makeSpeechService() -> SpeechRecognizerService {
        let service = SpeechRecognizerService()
        service.prefersOnDeviceRecognition = useOnDeviceRecognition
        return service
    }

    func makeAIService() -> any AIService {
        AIServiceFactory.makeService(
            provider: currentAIProvider,
            networkClient: networkClient,
            keychainManager: keychainManager
        )
    }

    func makeImageService() -> ImageGenerationService {
        ImageGenerationService(
            networkClient: networkClient,
            keychainManager: keychainManager
        )
    }

    func makeDreamRepository(context: ModelContext) -> DreamRepository {
        DreamRepository(modelContext: context)
    }

    func makeUniverseRepository(context: ModelContext) -> UniverseRepository {
        UniverseRepository(modelContext: context)
    }

    func updateAIProvider(_ provider: AIProvider) {
        currentAIProvider = provider
        UserDefaults.standard.set(provider.rawValue, forKey: "ai_provider")
    }

    // Speech recognition preferences
    var useOnDeviceRecognition: Bool {
        get {
            // Default to true (privacy-first) if not explicitly set
            if UserDefaults.standard.object(forKey: "use_on_device_recognition") == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: "use_on_device_recognition")
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "use_on_device_recognition")
        }
    }

    // Settings state - persisted in environment, never lost on view rebuild
    private(set) var savedSettingsKey: String = ""
    var selectedSettingsProvider: AIProvider = .openAI
    var settingsShowSavedConfirm = false
    var settingsShowError = false
    var settingsErrorMessage = ""

    func refreshSettingsKeyForCurrentProvider() {
        savedSettingsKey = (try? keychainManager.getAPIKey(for: selectedSettingsProvider)) ?? ""
    }

    func saveSettingsKey(_ key: String) {
        print("💾 [Settings] saveSettingsKey called. key=\(key.prefix(10))..., provider=\(selectedSettingsProvider.displayName)")
        guard key.trimmed.isNotEmpty else {
            print("⚠️ [Settings] Key is empty, aborting save")
            return
        }
        do {
            try keychainManager.saveAPIKey(key, for: selectedSettingsProvider)
            UserDefaults.standard.set(selectedSettingsProvider.rawValue, forKey: "ai_provider")
            currentAIProvider = selectedSettingsProvider
            savedSettingsKey = key
            settingsShowSavedConfirm = true
            print("✅ [Settings] Save complete, settingsShowSavedConfirm=\(settingsShowSavedConfirm)")
        } catch {
            settingsErrorMessage = error.localizedDescription
            settingsShowError = true
            print("❌ [Settings] Save threw error: \(error.localizedDescription)")
        }
    }

    func deleteSettingsKey() {
        print("🗑🗑🗑 [Settings] deleteSettingsKey called! Stack trace:")
        Thread.callStackSymbols.prefix(10).forEach { print("  \($0)") }
        try? keychainManager.deleteAPIKey(for: selectedSettingsProvider)
        savedSettingsKey = ""
    }

    var settingsHasSavedKey: Bool {
        savedSettingsKey.isNotEmpty
    }

    // MARK: - Navigation

    var shouldStartRecording = false

    func triggerRecording() {
        shouldStartRecording = true
    }

    func resetRecordingTrigger() {
        shouldStartRecording = false
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let startRecordingNotification = Notification.Name("com.lin.dreamjournal.ai.startRecording")
}
