import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ImportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var env: AppEnvironment

    let payload: InboxPayload?
    var onFinish: () -> Void

    @State private var rawText: String = ""
    @State private var conversation: ParsedConversation?
    @State private var friendName = ""
    @State private var myName = ""
    @State private var impression = ""
    @State private var picking = false
    @State private var distilling = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("步驟 1：匯入 LINE 對話檔") {
                    if conversation == nil {
                        Button("選擇 .txt 檔案") { picking = true }
                        Text("或從 LINE 點選「分享」→ 「AI 朋友」自動匯入。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Label("已載入 \(conversation?.messages.count ?? 0) 則訊息", systemImage: "checkmark.seal")
                    }
                }

                if let conversation {
                    Section("步驟 2：確認雙方名稱") {
                        Picker("朋友（要蒸餾的人）", selection: $friendName) {
                            ForEach(conversation.candidateNames, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                        Picker("我", selection: $myName) {
                            ForEach(conversation.candidateNames, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                    }

                    Section("步驟 3（可選）：你對這位朋友的主觀印象") {
                        TextField("例如：愛吐槽、講話直接、最近在追某齣劇…", text: $impression, axis: .vertical)
                            .lineLimit(3...6)
                    }

                    Section {
                        Button {
                            Task { await runDistill() }
                        } label: {
                            if distilling {
                                ProgressView().frame(maxWidth: .infinity)
                            } else {
                                Text("開始蒸餾").frame(maxWidth: .infinity)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(distilling || friendName.isEmpty || myName.isEmpty || friendName == myName)
                    }
                }

                if let error {
                    Section { Text(error).foregroundStyle(.red) }
                }
            }
            .navigationTitle("匯入對話")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { onFinish(); dismiss() }
                }
            }
            .fileImporter(isPresented: $picking, allowedContentTypes: [.plainText]) { result in
                handlePicked(result)
            }
            .task {
                if let payload {
                    rawText = payload.rawText
                    parseLoaded()
                }
            }
        }
    }

    private func handlePicked(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let needsScope = url.startAccessingSecurityScopedResource()
            defer { if needsScope { url.stopAccessingSecurityScopedResource() } }
            rawText = try String(contentsOf: url, encoding: .utf8)
            parseLoaded()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func parseLoaded() {
        do {
            let parsed = try LineParser().parse(text: rawText)
            conversation = parsed
            friendName = parsed.candidateNames.first ?? ""
            myName = parsed.candidateNames.dropFirst().first ?? ""
        } catch {
            self.error = "無法解析這份檔案：\(error.localizedDescription)"
        }
    }

    private func runDistill() async {
        guard let conversation else { return }
        distilling = true
        defer { distilling = false }
        do {
            let response = try await env.distill.distill(
                from: conversation,
                friendName: friendName,
                myName: myName,
                impression: impression.isEmpty ? nil : impression
            )
            let persona = Persona(
                slug: response.slug,
                friendName: friendName,
                myName: myName,
                personaFriend: response.personaFriend,
                personaMe: response.personaMe
            )
            context.insert(persona)
            try context.save()
            onFinish()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
