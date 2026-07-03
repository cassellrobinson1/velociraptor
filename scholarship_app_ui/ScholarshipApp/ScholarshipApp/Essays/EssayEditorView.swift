import SwiftUI

struct EssayEditorView: View {
    enum Mode {
        case create
        case edit(Essay)
    }

    let mode: Mode
    let onSaved: (Essay) -> Void

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var env: AppEnvironment

    @State private var title: String
    @State private var prompt: String
    @State private var body: String
    @State private var tagsRaw: String
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(mode: Mode, onSaved: @escaping (Essay) -> Void) {
        self.mode = mode
        self.onSaved = onSaved
        switch mode {
        case .create:
            _title = State(initialValue: "")
            _prompt = State(initialValue: "")
            _body = State(initialValue: "")
            _tagsRaw = State(initialValue: "")
        case .edit(let e):
            _title = State(initialValue: e.title)
            _prompt = State(initialValue: e.prompt ?? "")
            _body = State(initialValue: e.body)
            _tagsRaw = State(initialValue: e.tags.joined(separator: ", "))
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("Give this essay a title", text: $title)
                }
                Section("Prompt (optional)") {
                    TextField("What was the question?", text: $prompt, axis: .vertical)
                        .lineLimit(2...4)
                }
                Section("Body") {
                    TextEditor(text: $body)
                        .frame(minHeight: 200)
                    Text("\(wordCount(body)) words")
                        .font(.caption).foregroundColor(.secondary)
                }
                Section("Tags") {
                    TextField("comma, separated, tags", text: $tagsRaw)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                if let error = errorMessage {
                    Section {
                        Text(error).foregroundColor(.red)
                    }
                }
            }
            .navigationTitle(isEdit ? "Edit essay" : "New essay")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await save() }
                    } label: {
                        if isSaving { ProgressView() } else { Text("Save").fontWeight(.semibold) }
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || isSaving)
                }
            }
        }
    }

    private var isEdit: Bool {
        if case .edit = mode { return true } else { return false }
    }

    private func wordCount(_ text: String) -> Int {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return 0 }
        return trimmed.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count
    }

    private func save() async {
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        let tags = tagsRaw
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        do {
            let saved: Essay
            switch mode {
            case .create:
                saved = try await env.essays.create(
                    title: title, prompt: prompt.isEmpty ? nil : prompt,
                    body: body, tags: tags
                )
            case .edit(let existing):
                saved = try await env.essays.update(
                    id: existing.id, title: title,
                    prompt: prompt.isEmpty ? nil : prompt,
                    body: body, tags: tags
                )
            }
            onSaved(saved)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
