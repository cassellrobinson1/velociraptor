import Foundation

@MainActor
final class DiscoverViewModel: ObservableObject {
    enum LoadState: Equatable { case idle, loading, loaded, failed(String) }

    @Published private(set) var matches: [MatchedScholarship] = []
    @Published private(set) var loadState: LoadState = .idle
    @Published var searchText: String = ""

    private let repo: ScholarshipRepository

    init(repo: ScholarshipRepository = ScholarshipRepository()) {
        self.repo = repo
    }

    var filteredMatches: [MatchedScholarship] {
        guard !searchText.isEmpty else { return matches }
        let q = searchText.lowercased()
        return matches.filter { s in
            s.name.lowercased().contains(q)
                || (s.provider ?? "").lowercased().contains(q)
                || (s.description ?? "").lowercased().contains(q)
        }
    }

    func load() async {
        if case .loading = loadState { return }
        loadState = .loading
        do {
            matches = try await repo.fetchMatches()
            loadState = .loaded
        } catch {
            loadState = .failed(error.localizedDescription)
        }
    }

    func refresh() async {
        do {
            matches = try await repo.fetchMatches()
            loadState = .loaded
        } catch {
            loadState = .failed(error.localizedDescription)
        }
    }

    /// Applies interaction changes made in the detail sheet back into the local list
    /// so badges update without a round trip.
    func applyLocalUpdate(id: UUID, transform: (MatchedScholarship) -> MatchedScholarship) {
        if let idx = matches.firstIndex(where: { $0.id == id }) {
            matches[idx] = transform(matches[idx])
        }
    }
}
