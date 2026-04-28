import SwiftUI
import SwiftData

@main
struct LinePersonaApp: App {
    @StateObject private var env: AppEnvironment

    init() {
        do {
            _env = StateObject(wrappedValue: try AppEnvironment.live())
        } catch {
            fatalError("Failed to bootstrap AppEnvironment: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(env)
                .modelContainer(env.modelContainer)
        }
    }
}
