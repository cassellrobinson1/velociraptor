import Foundation

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var draft: UserProfile?
    @Published var isSaving = false
    @Published var isDeleting = false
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
        do {
            try await auth.signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Requests deletion and only signs the user out if the request succeeds.
    /// Returns false (and sets `errorMessage`) if the request failed so the UI
    /// does not falsely tell the user their data was deleted.
    @discardableResult
    func deleteAccount() async -> Bool {
        isDeleting = true
        errorMessage = nil
        defer { isDeleting = false }
        do {
            try await auth.deleteAccount()
            return true
        } catch {
            errorMessage = "We couldn't complete your deletion request: "
                + error.localizedDescription
                + " Please try again."
            return false
        }
    }
}
