import Foundation

struct DistillRequest: Encodable, Sendable {
    struct Sample: Encodable, Sendable {
        let timestamp: Date
        let sender: String
        let content: String
    }
    let friendName: String
    let myName: String
    let impression: String?
    let samples: [Sample]
}

struct DistillResponse: Decodable, Sendable {
    let personaFriend: String
    let personaMe: String
    let slug: String
}

/// Bridges the on-device parser to the `/distill` endpoint described in the
/// design doc. The endpoint runs Claude Opus 4.7 with the existing
/// `persona_analyzer.md` / `persona_builder.md` prompts.
struct DistillationService {
    let api: APIClient

    func distill(
        from conversation: ParsedConversation,
        friendName: String,
        myName: String,
        impression: String?
    ) async throws -> DistillResponse {
        let parser = LineParser()
        let sampled = parser.sample(conversation)
        let payload = DistillRequest(
            friendName: friendName,
            myName: myName,
            impression: impression,
            samples: sampled.map {
                .init(timestamp: $0.timestamp, sender: $0.sender, content: $0.content)
            }
        )
        return try await api.post("/distill", body: payload)
    }
}
