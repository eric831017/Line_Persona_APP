import SwiftUI
import SwiftData

struct PersonaListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Persona.updatedAt, order: .reverse) private var personas: [Persona]

    @State private var importing = false

    var body: some View {
        NavigationStack {
            Group {
                if personas.isEmpty {
                    EmptyStateView { importing = true }
                } else {
                    List {
                        ForEach(personas) { persona in
                            NavigationLink(value: persona) {
                                PersonaRow(persona: persona)
                            }
                        }
                        .onDelete(perform: delete)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("AI 朋友")
            .navigationDestination(for: Persona.self) { persona in
                ChatView(persona: persona)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        importing = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $importing) {
                ImportView(payload: nil) { importing = false }
            }
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            context.delete(personas[index])
        }
    }
}

private struct PersonaRow: View {
    let persona: Persona

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(LinearGradient(colors: [.blue, .purple], startPoint: .top, endPoint: .bottom))
                .frame(width: 44, height: 44)
                .overlay(
                    Text(String(persona.friendName.prefix(1)))
                        .foregroundStyle(.white)
                        .font(.headline)
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(persona.friendName).font(.headline)
                Text("更新於 \(persona.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct EmptyStateView: View {
    let action: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.2.wave.2")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("還沒有任何 AI 朋友").font(.headline)
            Text("從 LINE 分享一段對話紀錄到本 App，或點下方按鈕手動匯入。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("匯入對話", action: action)
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}
