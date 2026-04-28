import Foundation
import SwiftData

enum MessageRole: String, Codable, Sendable {
    case me
    case friend
    case system
}

enum ChatMode: String, Codable, Sendable {
    case normal
    case compare
}

@Model
final class Message {
    @Attribute(.unique) var id: UUID
    var roleRaw: String
    var modeRaw: String
    var content: String
    var createdAt: Date
    var alternativeContent: String?

    var persona: Persona?

    var role: MessageRole {
        get { MessageRole(rawValue: roleRaw) ?? .system }
        set { roleRaw = newValue.rawValue }
    }

    var mode: ChatMode {
        get { ChatMode(rawValue: modeRaw) ?? .normal }
        set { modeRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        role: MessageRole,
        mode: ChatMode = .normal,
        content: String,
        alternativeContent: String? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.roleRaw = role.rawValue
        self.modeRaw = mode.rawValue
        self.content = content
        self.alternativeContent = alternativeContent
        self.createdAt = createdAt
    }
}
