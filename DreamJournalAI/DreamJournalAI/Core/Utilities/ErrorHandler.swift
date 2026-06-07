import SwiftUI

/// Centralized error handling with user-facing alerts
@Observable
final class ErrorHandler {
    private(set) var currentError: AppError?
    private(set) var errorHistory: [AppError] = []

    struct AppError: Identifiable {
        let id = UUID()
        let timestamp: Date
        let message: String
        let underlyingError: Error?
        let category: ErrorCategory
    }

    enum ErrorCategory {
        case network
        case aiService
        case speechRecognition
        case imageGeneration
        case storage
        case unknown

        var icon: String {
            switch self {
            case .network: return "wifi.slash"
            case .aiService: return "brain.head.profile"
            case .speechRecognition: return "waveform"
            case .imageGeneration: return "photo"
            case .storage: return "externaldrive"
            case .unknown: return "exclamationmark.triangle"
            }
        }
    }

    func handle(_ error: Error, category: ErrorCategory = .unknown, file: String = #file, line: Int = #line) {
        let message = error.localizedDescription
        let appError = AppError(
            timestamp: Date(),
            message: message,
            underlyingError: error,
            category: category
        )

        errorHistory.append(appError)
        currentError = appError

        // Log for debugging
        #if DEBUG
        print("⚠️ [\(category)] \(message)")
        print("   at \(file):\(line)")
        #endif
    }

    func dismissCurrent() {
        currentError = nil
    }

    func clearHistory() {
        errorHistory.removeAll()
    }
}
