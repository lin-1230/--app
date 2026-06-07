import Foundation
import Security

final class KeychainManager: Sendable {
    private let service = "com.lin.dreamjournal.ai"

    enum KeychainError: LocalizedError {
        case itemNotFound
        case unexpectedStatus(OSStatus)
        case invalidData
        case saveFailed(OSStatus)

        var errorDescription: String? {
            switch self {
            case .itemNotFound:
                return "API key not found in keychain"
            case .unexpectedStatus(let status):
                return "Keychain error: \(status)"
            case .invalidData:
                return "Invalid keychain data"
            case .saveFailed(let status):
                return "Keychain save failed with status: \(status)"
            }
        }
    }

    // MARK: - Save

    func saveAPIKey(_ key: String, for provider: AIProvider) throws {
        guard let data = key.data(using: .utf8) else {
            throw KeychainError.invalidData
        }

        let account = provider.keychainAccount

        // Try to update existing item first
        let updateQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let updateAttributes: [String: Any] = [
            kSecValueData as String: data
        ]

        let updateStatus = SecItemUpdate(updateQuery as CFDictionary, updateAttributes as CFDictionary)
        print("🔑 [Keychain] SecItemUpdate status: \(updateStatus)")

        if updateStatus == errSecSuccess {
            print("✅ [Keychain] Updated existing key for \(provider.displayName)")
            return
        }

        // If item doesn't exist or update failed, add new
        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
        print("🔑 [Keychain] SecItemAdd status: \(addStatus)")

        if addStatus == errSecSuccess {
            print("✅ [Keychain] Saved new key for \(provider.displayName)")
            return
        }

        // If duplicate (race condition), try update one more time
        if addStatus == errSecDuplicateItem {
            let retryStatus = SecItemUpdate(updateQuery as CFDictionary, updateAttributes as CFDictionary)
            print("🔑 [Keychain] Retry update status: \(retryStatus)")
            if retryStatus == errSecSuccess {
                print("✅ [Keychain] Updated key on retry for \(provider.displayName)")
                return
            }
            throw KeychainError.saveFailed(retryStatus)
        }

        throw KeychainError.saveFailed(addStatus)
    }

    // MARK: - Read

    func getAPIKey(for provider: AIProvider) throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: provider.keychainAccount,
            kSecMatchLimit as String: kSecMatchLimitOne,
            kSecReturnData as String: true
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        print("🔍 [Keychain] Read status for \(provider.displayName): \(status)")

        guard status == errSecSuccess else {
            if status == errSecItemNotFound {
                throw KeychainError.itemNotFound
            }
            throw KeychainError.unexpectedStatus(status)
        }

        guard let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else {
            throw KeychainError.invalidData
        }

        print("✅ [Keychain] Found key for \(provider.displayName)")
        return string
    }

    // MARK: - Delete

    func deleteAPIKey(for provider: AIProvider) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: provider.keychainAccount
        ]

        let status = SecItemDelete(query as CFDictionary)
        print("🗑 [Keychain] Delete status for \(provider.displayName): \(status)")

        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    func hasAPIKey(for provider: AIProvider) -> Bool {
        (try? getAPIKey(for: provider)) != nil
    }
}

// MARK: - AIProvider Keychain Extension

extension AIProvider {
    var keychainAccount: String {
        switch self {
        case .openAI: return "openai_api_key"
        case .anthropic: return "anthropic_api_key"
        case .gemini: return "gemini_api_key"
        case .deepseek: return "deepseek_api_key"
        }
    }
}
