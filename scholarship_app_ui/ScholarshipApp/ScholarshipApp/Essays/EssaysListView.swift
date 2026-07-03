import SwiftUI

struct EssaysListView: View {
    @StateObject private var viewModel = EssaysViewModel()
    @State private var editing: Essay?
    @State private var showingNew = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.essays) { essay in
                    Button { editing = essay } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(essay.title.isEmpty ? "Untitled" : essay.title)
                                .font(.headline)
                            if let prompt = essay.prompt, !prompt.isEmpty {
                                Text(prompt).font(.caption).foregroundColor(.secondary).lineLimit(1)
                            }
                            Text("\(essay.wordCount) words · updated \(essay.updatedAt, style: .date)")
                                .font(.caption2).foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { indexSet in
                    for i in indexSet {
                        let target = viewModel.essays[i]
                        Task { await viewModel.delete(target) }
                    }
                }
            }
            .overlay {
                if viewModel.essays.isEmpty && !viewModel.isLoading {
                    ContentUnavailableView(
                        "No essays yet",
                        systemImage: "square.and.pencil",
                        description: Text("Save your best answers here so you can reuse them across applications.")
                    )
                }
            }
            .navigationTitle("Essays")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingNew = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .task { await viewModel.load() }
            .refreshable { await viewModel.load() }
            .sheet(isPresented: $showingNew) {
                EssayEditorView(mode: .create) { saved in
                    viewModel.upsertLocal(saved)
                }
            }
            .sheet(item: $editing) { essay in
                EssayEditorView(mode: .edit(essay)) { saved in
                    viewModel.upsertLocal(saved)
                }
            }
        }
    }
}
