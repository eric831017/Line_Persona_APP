import Foundation

/// Stores the Sign in with Apple JWT plus the local Apple user identifier.
/// The harness in `RootView` redirects unauthenticated users to onboarding.
actor AuthStore: AuthTokenProvider {
    private let keychain: KeychainStore
    private let tokenKey = "auth.token"
    private let userKey = "auth.user"

    init(keychain: KeychainStore = KeychainStore()) {
        self.keychain = keychain
    }

    func currentToken() async -> String? {
        keychain.get(tokenKey).flatMap { String(data: $0, encoding: .utf8) }
    }

    func currentUser() async -> String? {
        keychain.get(userKey).flatMap { String(data: $0, encoding: .utf8) }
    }

    func store(token: String, user: String) throws {
        try keychain.set(Data(token.utf8), for: tokenKey)
        try keychain.set(Data(user.utf8), for: userKey)
    }

    func signOut() {
        keychain.delete(tokenKey)
        keychain.delete(userKey)
    }
}
