import Foundation
import Security

/// Minimal Keychain wrapper. Stores short-lived tokens (Sign in with Apple
/// JWT) and per-persona symmetric keys behind the `kSecAttrAccessibleAfterFirstUnlock`
/// class so background tasks can still decrypt history.
struct KeychainStore {
    enum KeychainError: Error {
        case unhandled(OSStatus)
    }

    private let service: String

    init(service: String = "ai.linepersona.app") {
        self.service = service
    }

    func set(_ data: Data, for key: String) throws {
        var query = baseQuery(for: key)
        SecItemDelete(query as CFDictionary)
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError.unhandled(status) }
    }

    func get(_ key: String) -> Data? {
        var query = baseQuery(for: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess else { return nil }
        return item as? Data
    }

    func delete(_ key: String) {
        SecItemDelete(baseQuery(for: key) as CFDictionary)
    }

    private func baseQuery(for key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
    }
}
