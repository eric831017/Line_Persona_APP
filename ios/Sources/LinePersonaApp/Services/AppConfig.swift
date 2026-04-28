import Foundation

enum AppConfig {
    /// Cloudflare Worker base URL. Override per build via `Info.plist` →
    /// `LP_API_BASE_URL`, or via the `LP_API_BASE_URL` environment variable in
    /// the scheme for local development.
    static let apiBaseURL: URL = {
        if let env = ProcessInfo.processInfo.environment["LP_API_BASE_URL"],
           let url = URL(string: env) {
            return url
        }
        if let plist = Bundle.main.object(forInfoDictionaryKey: "LP_API_BASE_URL") as? String,
           let url = URL(string: plist) {
            return url
        }
        return URL(string: "https://api.linepersona.ai")!
    }()

    static let appGroupIdentifier = "group.ai.linepersona.shared"

    /// Filename used by the Share Extension to hand a parsed transcript over
    /// to the main app via the App Group container.
    static let inboxFilename = "inbox.json"
}
