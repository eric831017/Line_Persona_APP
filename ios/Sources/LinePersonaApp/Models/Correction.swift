import Foundation
import SwiftData

@Model
final class Correction {
    @Attribute(.unique) var id: UUID
    var originalReply: String
    var correctedReply: String
    var note: String
    var appliedAt: Date

    var persona: Persona?

    init(
        id: UUID = UUID(),
        originalReply: String,
        correctedReply: String,
        note: String = "",
        appliedAt: Date = .now
    ) {
        self.id = id
        self.originalReply = originalReply
        self.correctedReply = correctedReply
        self.note = note
        self.appliedAt = appliedAt
    }
}
