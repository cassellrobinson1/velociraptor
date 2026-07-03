import Foundation

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var draft: UserProfile?
    @Published var isSaving = false
    @Published var errorMessage: String?
    @Published var infoMessage: String?

    private let profiles: ProfileRepository
    private let auth: AuthRepository

    init(
        profiles: ProfileRepository = ProfileRepository(),
        auth: AuthRepository = .shared
    ) {
        self.profiles = profiles
        self.auth = auth
    }

    func load() async {
        do {
            draft = try await profiles.fetchCurrentProfile()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func save() async {
        guard let toSave = draft else { return }
        isSaving = true
        defer { isSaving = false }
        do {
            let saved = try await profiles.updateProfile(toSave)
            draft = saved
            infoMessage = "Saved."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signOut() async {
        try? await auth.signOut()
    }

    func deleteAccount() async {
        try? await auth.deleteAccount()
    }
}
