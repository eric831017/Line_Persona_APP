import SwiftUI
import SwiftData

struct RootView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.scenePhase) private var scenePhase
    @State private var hasAuthenticated = false
    @State private var pendingInbox: InboxPayload?

    var body: some View {
        Group {
            if hasAuthenticated {
                PersonaListView()
                    .sheet(item: Binding(
                        get: { pendingInbox.map(InboxItem.init) },
                        set: { pendingInbox = $0?.payload }
                    )) { item in
                        ImportView(payload: item.payload) {
                            pendingInbox = nil
                            InboxBridge.clear()
                        }
                    }
            } else {
                OnboardingView(onSignedIn: { hasAuthenticated = true })
            }
        }
        .task {
            hasAuthenticated = await env.auth.currentToken() != nil
            await checkInbox()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await checkInbox() } }
        }
    }

    private func checkInbox() async {
        if let payload = try? InboxBridge.read() {
            pendingInbox = payload
        }
    }
}

private struct InboxItem: Identifiable {
    let payload: InboxPayload
    var id: Date { payload.receivedAt }
}
