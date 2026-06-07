import AppIntents
import SwiftUI

// MARK: - Start Recording Intent

struct StartDreamRecordingIntent: AppIntent {
    static let title: LocalizedStringResource = "开始录音"
    static let description = IntentDescription(
        "立即开始录音，记录你的梦境。",
        categoryName: "Recording"
    )
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(
            name: .startRecordingNotification,
            object: nil
        )
        return .result()
    }
}

// MARK: - App Shortcuts Provider

struct DreamJournalShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartDreamRecordingIntent(),
            phrases: [
                "记录梦境 in ${applicationName}",
                "开始录音 in ${applicationName}",
                "录制梦境 in ${applicationName}",
                "Record a dream in ${applicationName}"
            ],
            shortTitle: "开始录音",
            systemImageName: "mic.fill"
        )
    }
}
