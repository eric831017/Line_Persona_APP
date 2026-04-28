import Foundation
import SwiftData

/// Composition root injected through `.environment(\.appEnvironment)`.
/// Pulled out of `App.swift` so previews can override individual services
/// without spinning up real network or keychain access.
@MainActor
final class AppEnvironment: ObservableObject {
    let auth: AuthStore
    let api: APIClient
    let distill: DistillationService
    let chat: ChatService
    let modelContainer: ModelContainer

    init(
        auth: AuthStore,
        api: APIClient,
        modelContainer: ModelContainer
    ) {
        self.auth = auth
        self.api = api
        self.distill = DistillationService(api: api)
        self.chat = ChatService(api: api)
        self.modelContainer = modelContainer
    }

    static func live() throws -> AppEnvironment {
        let auth = AuthStore()
        let api = APIClient(auth: auth)
        let schema = Schema([Persona.self, Message.self, Correction.self])
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true
        )
        let container = try ModelContainer(for: schema, configurations: [config])
        return AppEnvironment(auth: auth, api: api, modelContainer: container)
    }
}
