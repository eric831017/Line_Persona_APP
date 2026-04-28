import SwiftUI
import SwiftData

struct ChatView: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var env: AppEnvironment

    @Bindable var persona: Persona

    @State private var draft = ""
    @State private var sending = false
    @State private var compareMode = false
    @State private var error: String?
    @State private var correctingTarget: Message?

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(sortedMessages) { msg in
                            MessageBubble(message: msg) {
                                correctingTarget = msg
                            }
                            .id(msg.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: sortedMessages.count) { _, _ in
                    if let last = sortedMessages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            if let error {
                Text(error).foregroundStyle(.red).font(.footnote).padding(.horizontal)
            }

            inputBar
        }
        .navigationTitle(persona.friendName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Toggle(isOn: $compareMode) {
                    Label("比對", systemImage: "rectangle.split.2x1")
                }
                .toggleStyle(.button)
            }
        }
        .sheet(item: $correctingTarget) { target in
            CorrectionSheet(persona: persona, target: target) { updated in
                persona.personaFriend = updated
                persona.updatedAt = .now
                try? context.save()
                correctingTarget = nil
            }
        }
    }

    private var sortedMessages: [Message] {
        persona.messages.sorted { $0.createdAt < $1.createdAt }
    }

    private var inputBar: some View {
        HStack(spacing: 8) {
            TextField("輸入訊息…", text: $draft, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...4)
            Button {
                Task { await send() }
            } label: {
                if sending {
                    ProgressView()
                } else {
                    Image(systemName: "paperplane.fill")
                }
            }
            .disabled(sending || draft.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding()
        .background(.thinMaterial)
    }

    private func send() async {
        let text = draft.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        draft = ""
        sending = true
        defer { sending = false }

        let userMsg = Message(role: .me, content: text)
        userMsg.persona = persona
        context.insert(userMsg)
        try? context.save()

        do {
            let history = sortedMessages.map { ChatTurn(role: $0.role, content: $0.content) }
            let mode: ChatMode = compareMode ? .compare : .normal
            let response = try await env.chat.reply(
                persona: persona,
                history: history,
                userMessage: text,
                mode: mode
            )
            let reply = Message(
                role: .friend,
                mode: mode,
                content: response.friendReply,
                alternativeContent: response.userLikelyReply
            )
            reply.persona = persona
            context.insert(reply)
            persona.updatedAt = .now
            try context.save()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

private struct MessageBubble: View {
    let message: Message
    let onCorrect: () -> Void

    var body: some View {
        HStack {
            if message.role == .me { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 4) {
                Text(message.content)
                    .padding(10)
                    .background(message.role == .me ? Color.accentColor.opacity(0.18) : Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                if message.mode == .compare, let alt = message.alternativeContent {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("你過去可能會這樣說")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(alt)
                            .padding(8)
                            .background(Color.yellow.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }

                if message.role == .friend {
                    Button("他不會這樣說…", action: onCorrect)
                        .font(.caption)
                        .buttonStyle(.borderless)
                }
            }
            if message.role == .friend { Spacer(minLength: 40) }
        }
    }
}

private struct CorrectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var env: AppEnvironment

    let persona: Persona
    let target: Message
    var onApplied: (String) -> Void

    @State private var correctedReply = ""
    @State private var note = ""
    @State private var sending = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("原始回應") { Text(target.content).foregroundStyle(.secondary) }
                Section("他真的會這樣說") {
                    TextField("輸入更貼近他的回應", text: $correctedReply, axis: .vertical)
                        .lineLimit(2...6)
                }
                Section("補充（可選）") {
                    TextField("例如：他從不主動關心人", text: $note, axis: .vertical)
                }
                if let error { Section { Text(error).foregroundStyle(.red) } }
            }
            .navigationTitle("修正 persona")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("套用") { Task { await apply() } }
                        .disabled(sending || correctedReply.isEmpty)
                }
            }
        }
    }

    private func apply() async {
        sending = true
        defer { sending = false }
        do {
            let response = try await env.chat.correct(
                persona: persona,
                originalReply: target.content,
                correctedReply: correctedReply,
                note: note
            )
            onApplied(response.personaFriend)
        } catch {
            self.error = error.localizedDescription
        }
    }
}
