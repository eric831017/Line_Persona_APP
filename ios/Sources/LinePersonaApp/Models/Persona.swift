import Foundation
import SwiftData

@Model
final class Persona {
    @Attribute(.unique) var id: UUID
    var slug: String
    var friendName: String
    var myName: String
    var personaFriend: String
    var personaMe: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Message.persona)
    var messages: [Message] = []

    @Relationship(deleteRule: .cascade, inverse: \Correction.persona)
    var corrections: [Correction] = []

    init(
        id: UUID = UUID(),
        slug: String,
        friendName: String,
        myName: String,
        personaFriend: String,
        personaMe: String,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.slug = slug
        self.friendName = friendName
        self.myName = myName
        self.personaFriend = personaFriend
        self.personaMe = personaMe
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
