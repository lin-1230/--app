import Foundation
import SwiftUI
import Observation

@MainActor
@Observable
final class SettingsViewModel {
    private let keychainManager: KeychainManager
    private let networkMonitor: NetworkMonitor
    private(set) var errorHandler = ErrorHandler()

    var apiKeyText: String = ""
    var selectedProvider: AIProvider = .openAI
    var hasSavedKey: Bool = false
    var isConnected: Bool = true
    var isSaving = false
    var showSaveConfirmation = false
    var showError = false

    // App info
    let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"

    init(keychainManager: KeychainManager, networkMonitor: NetworkMonitor) {
        self.keychainManager = keychainManager
        self.networkMonitor = networkMonitor

        // Load existing
        if let savedProvider = UserDefaults.standard.string(forKey: "ai_provider"),
           let provider = AIProvider(rawValue: savedProvider) {
            selectedProvider = provider
        }

        // Load existing API key for current provider
        apiKeyText = (try? keychainManager.getAPIKey(for: selectedProvider)) ?? ""
        hasSavedKey = apiKeyText.isNotEmpty
    }

    /// Called when user switches provider in the picker
    func providerDidChange(to newProvider: AIProvider) {
        selectedProvider = newProvider
        apiKeyText = (try? keychainManager.getAPIKey(for: newProvider)) ?? ""
        hasSavedKey = apiKeyText.isNotEmpty
    }

    func saveAPIKey() {
        guard apiKeyText.isNotEmpty else {
            errorHandler.handle(
                NSError(domain: "Settings", code: -1,
                       userInfo: [NSLocalizedDescriptionKey: "API key cannot be empty"]),
                category: .aiService
            )
            showError = true
            return
        }

        isSaving = true
        defer { isSaving = false }

        do {
            try keychainManager.saveAPIKey(apiKeyText, for: selectedProvider)
            UserDefaults.standard.set(selectedProvider.rawValue, forKey: "ai_provider")
            hasSavedKey = true
            showSaveConfirmation = true
            HapticManager.success()
        } catch {
            errorHandler.handle(error, category: .storage)
            showError = true
        }
    }

    func deleteAPIKey() {
        do {
            try keychainManager.deleteAPIKey(for: selectedProvider)
            apiKeyText = ""
            hasSavedKey = false
            HapticManager.success()
        } catch {
            errorHandler.handle(error, category: .storage)
            showError = true
        }
    }

    func checkConnection() {
        isConnected = networkMonitor.isConnected
    }
}
