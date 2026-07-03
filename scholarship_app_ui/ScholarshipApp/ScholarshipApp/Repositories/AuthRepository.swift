import Foundation
import Supabase
import AuthenticationServices

@MainActor
final class AuthRepository: ObservableObject {
    static let shared = AuthRepository()

    @Published private(set) var session: Session?
    @Published private(set) var isBootstrapping = true

    private let client: SupabaseClient
    private var authStateTask: Task<Void, Never>?

    init(client: SupabaseClient = SupabaseClientProvider.shared) {
        self.client = client
    }

    func bootstrap() async {
        do {
            let current = try await client.auth.session
            self.session = current
        } catch {
            self.session = nil
        }
        isBootstrapping = false
        listenForAuthChanges()
    }

    private func listenForAuthChanges() {
        authStateTask?.cancel()
        authStateTask = Task { [weak self] in
            guard let self else { return }
            for await (event, session) in await self.client.auth.authStateChanges {
                switch event {
                case .signedIn, .tokenRefreshed, .userUpdated:
                    self.session = session
                case .signedOut, .userDeleted:
                    self.session = nil
                default:
                    self.session = session
                }
            }
        }
    }

    // MARK: - Email / password

    func signUp(email: String, password: String) async throws {
        try await client.auth.signUp(email: email, password: password)
    }

    func signIn(email: String, password: String) async throws {
        try await client.auth.signIn(email: email, password: password)
    }

    func sendPasswordReset(email: String) async throws {
        try await client.auth.resetPasswordForEmail(email)
    }

    // MARK: - Sign in with Apple

    func signInWithApple(idToken: String, nonce: String) async throws {
        try await client.auth.signInWithIdToken(
            credentials: .init(provider: .apple, idToken: idToken, nonce: nonce)
        )
    }

    // MARK: - Sign out / delete

    func signOut() async throws {
        try await client.auth.signOut()
        session = nil
    }

    /// Requests account deletion server-side, then signs out.
    ///
    /// The deletion request must succeed before we sign out; otherwise the user
    /// would be told their data was removed when it was not. Any RPC failure is
    /// propagated so the UI can surface it and keep the session intact.
    func deleteAccount() async throws {
        try await client.rpc("request_account_deletion").execute()
        try await signOut()
    }
}
