import SwiftUI
import AuthenticationServices

struct OnboardingView: View {
    @EnvironmentObject private var env: AppEnvironment
    let onSignedIn: () -> Void

    @State private var consented = false
    @State private var error: String?

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("AI 朋友")
                .font(.largeTitle).bold()
            Text("把你的 LINE 對話蒸餾成可以聊天的 AI 朋友。")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal)

            Toggle(isOn: $consented) {
                Text("我確認我有權使用要匯入的對話紀錄。")
                    .font(.footnote)
            }
            .padding(.horizontal)

            SignInWithAppleButton(.signIn,
                onRequest: { request in
                    request.requestedScopes = [.fullName, .email]
                },
                onCompletion: handle
            )
            .signInWithAppleButtonStyle(.black)
            .frame(height: 48)
            .padding(.horizontal)
            .disabled(!consented)
            .opacity(consented ? 1 : 0.5)

            if let error {
                Text(error).foregroundStyle(.red).font(.footnote)
            }
            Spacer()
        }
    }

    private func handle(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .failure(let err):
            error = err.localizedDescription
        case .success(let auth):
            guard
                let credential = auth.credential as? ASAuthorizationAppleIDCredential,
                let tokenData = credential.identityToken,
                let token = String(data: tokenData, encoding: .utf8)
            else {
                error = "無法讀取 Apple ID token"
                return
            }
            Task {
                do {
                    try await env.auth.store(token: token, user: credential.user)
                    onSignedIn()
                } catch {
                    self.error = error.localizedDescription
                }
            }
        }
    }
}
