import Foundation

/// Payload the Share Extension drops into the App Group container so the main
/// app can pick it up next time it foregrounds.
struct InboxPayload: Codable, Sendable {
    var receivedAt: Date
    var rawText: String
    var candidateNames: [String]
}

enum InboxBridge {
    static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppConfig.appGroupIdentifier)?
            .appendingPathComponent(AppConfig.inboxFilename)
    }

    static func write(_ payload: InboxPayload) throws {
        guard let url = fileURL else { return }
        let data = try JSONEncoder.iso.encode(payload)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
    }

    static func read() throws -> InboxPayload? {
        guard let url = fileURL, FileManager.default.fileExists(atPath: url.path) else { return nil }
        let data = try Data(contentsOf: url)
        return try JSONDecoder.iso.decode(InboxPayload.self, from: data)
    }

    static func clear() {
        guard let url = fileURL else { return }
        try? FileManager.default.removeItem(at: url)
    }
}

private extension JSONEncoder {
    static let iso: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()
}

private extension JSONDecoder {
    static let iso: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()
}
