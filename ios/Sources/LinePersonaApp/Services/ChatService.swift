import Foundation

struct ChatTurn: Codable, Sendable {
    let role: MessageRole
    let content: String
}

struct ChatRequest: Encodable, Sendable {
    let personaFriend: String
    let personaMe: String
    let history: [ChatTurn]
    let userMessage: String
    let mode: ChatMode
}

struct ChatResponse: Decodable, Sendable {
    /// What the friend would reply.
    let friendReply: String
    /// Optional: when `mode == .compare`, what the user historically would have said.
    let userLikelyReply: String?
}

struct CorrectRequest: Encodable, Sendable {
    let personaFriend: String
    let originalReply: String
    let correctedReply: String
    let note: String
}

struct CorrectResponse: Decodable, Sendable {
    let personaFriend: String
}

struct ChatService {
    let api: APIClient

    func reply(
        persona: Persona,
        history: [ChatTurn],
        userMessage: String,
        mode: ChatMode
    ) async throws -> ChatResponse {
        try await api.post("/chat", body: ChatRequest(
            personaFriend: persona.personaFriend,
            personaMe: persona.personaMe,
            history: history,
            userMessage: userMessage,
            mode: mode
        ))
    }

    func correct(
        persona: Persona,
        originalReply: String,
        correctedReply: String,
        note: String
    ) async throws -> CorrectResponse {
        try await api.post("/correct", body: CorrectRequest(
            personaFriend: persona.personaFriend,
            originalReply: originalReply,
            correctedReply: correctedReply,
            note: note
        ))
    }
}
