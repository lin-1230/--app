import Foundation
import SwiftData
import CloudKit
import CoreData

/// Manages iCloud sync status and availability for the dream journal
@Observable
final class iCloudSyncService: @unchecked Sendable {
    private(set) var syncStatus: SyncStatus = .unknown
    private(set) var isAvailable: Bool = false
    private(set) var lastSyncDate: Date?

    enum SyncStatus: String {
        case unknown = "Checking..."
        case available = "Available"
        case unavailable = "Not Available"
        case syncing = "Syncing..."
        case synced = "Up to Date"
        case error = "Sync Error"

        var icon: String {
            switch self {
            case .unknown: return "icloud.slash"
            case .available: return "icloud"
            case .unavailable: return "icloud.slash"
            case .syncing: return "icloud.and.arrow.up"
            case .synced: return "icloud.fill"
            case .error: return "icloud.slash.fill"
            }
        }

        var color: String {
            switch self {
            case .unknown, .unavailable: return "gray"
            case .available, .synced: return "blue"
            case .syncing: return "purple"
            case .error: return "red"
            }
        }
    }

    init() {
        checkAvailability()
        setupNotifications()
    }

    func checkAvailability() {
        let container = CKContainer.default()
        container.accountStatus { [weak self] status, error in
            // Extract values before crossing actor boundary
            let errorDesc = error?.localizedDescription
            let isAvailable = status == .available
            let isRestricted = status == .noAccount || status == .restricted ||
                               status == .couldNotDetermine || status == .temporarilyUnavailable

            Task { @MainActor [weak self] in
                guard let self else { return }
                if let desc = errorDesc {
                    self.syncStatus = .error
                    self.isAvailable = false
                    #if DEBUG
                    print("iCloud error: \(desc)")
                    #endif
                    return
                }

                if isAvailable {
                    self.syncStatus = .available
                    self.isAvailable = true
                } else if isRestricted {
                    self.syncStatus = .unavailable
                    self.isAvailable = false
                } else {
                    self.syncStatus = .unknown
                    self.isAvailable = false
                }
            }
        }
    }

    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let event = notification.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                    as? NSPersistentCloudKitContainer.Event else { return }

            // Extract values before crossing actor boundary
            let eventType = event.type
            let succeeded = event.succeeded
            let endDate = event.endDate
            let eventError = event.error?.localizedDescription

            Task { @MainActor [weak self] in
                guard let self else { return }
                switch eventType {
                case .setup:
                    self.syncStatus = .available
                case .import:
                    self.syncStatus = .syncing
                case .export:
                    self.syncStatus = .syncing
                @unknown default:
                    break
                }

                if succeeded {
                    self.syncStatus = .synced
                    self.lastSyncDate = endDate
                } else if let errorDesc = eventError {
                    self.syncStatus = .error
                    #if DEBUG
                    print("CloudKit sync error: \(errorDesc)")
                    #endif
                }
            }
        }
    }

    /// Request a manual sync
    func requestSync() {
        syncStatus = .syncing
        // SwiftData + CloudKit handles sync automatically,
        // this just updates the UI state
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            if self?.syncStatus == .syncing {
                self?.syncStatus = .synced
            }
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - CloudKit Configuration Helper

extension ModelConfiguration {
    /// Create a ModelConfiguration with iCloud sync enabled
    static func cloudSynced(
        schema: Schema,
        cloudKitContainerIdentifier: String = "iCloud.com.lin.dreamjournal.ai"
    ) -> ModelConfiguration {
        ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            cloudKitDatabase: .private(cloudKitContainerIdentifier)
        )
    }
}
