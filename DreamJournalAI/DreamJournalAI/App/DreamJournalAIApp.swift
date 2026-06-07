import SwiftUI
import SwiftData

// MARK: - App Shortcut Handler

@Observable
final class AppShortcutHandler: @unchecked Sendable {
    static let shared = AppShortcutHandler()
    var pendingShortcut: UIApplicationShortcutItem?
}

// MARK: - App Delegate

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        if let shortcutItem = options.shortcutItem {
            AppShortcutHandler.shared.pendingShortcut = shortcutItem
        }
        let config = UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
        config.delegateClass = SceneDelegate.self
        return config
    }

    func application(
        _ application: UIApplication,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        AppShortcutHandler.shared.pendingShortcut = shortcutItem
        completionHandler(true)
    }
}

// MARK: - Scene Delegate

final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(
        _ windowScene: UIWindowScene,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        AppShortcutHandler.shared.pendingShortcut = shortcutItem
        completionHandler(true)
    }
}

// MARK: - App

@main
struct DreamJournalAIApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @State private var appEnvironment = AppEnvironment()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appEnvironment)
                .modelContainer(appEnvironment.modelContainer)
                .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Content View

struct ContentView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                DreamTimelineView()
            }
            .tabItem {
                Label("梦境", systemImage: "moon.stars.fill")
            }
            .tag(0)

            NavigationStack {
                DreamUniverseView()
            }
            .tabItem {
                Label("梦境宇宙", systemImage: "globe.asia.australia.fill")
            }
            .tag(1)

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("设置", systemImage: "gearshape.fill")
            }
            .tag(2)
        }
        .tint(AppTheme.accentColor)
        .fullScreenCover(isPresented: Binding(
            get: { env.shouldStartRecording },
            set: { newValue in
                if !newValue { env.resetRecordingTrigger() }
            }
        )) {
            NavigationStack {
                RecordingView()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active, let shortcut = AppShortcutHandler.shared.pendingShortcut {
                AppShortcutHandler.shared.pendingShortcut = nil
                if shortcut.type == "com.lin.dreamjournal.ai.start-recording" {
                    env.triggerRecording()
                }
            }
        }
    }
}
