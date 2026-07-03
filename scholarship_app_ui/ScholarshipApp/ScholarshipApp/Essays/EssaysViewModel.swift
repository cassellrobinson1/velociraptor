import Foundation

@MainActor
final class EssaysViewModel: ObservableObject {
    @Published private(set) var essays: [Essay] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let repo: EssayRepository

    init(repo: EssayRepository = EssayRepository()) {
        self.repo = repo
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            essays = try await repo.fetchEssays()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func delete(_ essay: Essay) async {
        do {
            try await repo.delete(id: essay.id)
            essays.removeAll { $0.id == essay.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func upsertLocal(_ essay: Essay) {
        if let idx = essays.firstIndex(where: { $0.id == essay.id }) {
            essays[idx] = essay
        } else {
            essays.insert(essay, at: 0)
        }
    }
}
