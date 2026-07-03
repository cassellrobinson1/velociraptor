import Foundation

@MainActor
final class FavoritesViewModel: ObservableObject {
    @Published private(set) var favorites: [MatchedScholarship] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let repo: ScholarshipRepository

    init(repo: ScholarshipRepository = ScholarshipRepository()) {
        self.repo = repo
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            favorites = try await repo.fetchFavorites()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func applyLocalUpdate(id: UUID, transform: (MatchedScholarship) -> MatchedScholarship) {
        if let idx = favorites.firstIndex(where: { $0.id == id }) {
            let updated = transform(favorites[idx])
            if updated.isFavorited {
                favorites[idx] = updated
            } else {
                favorites.remove(at: idx)
            }
        }
    }
}
