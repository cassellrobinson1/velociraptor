import Foundation
import Supabase

@MainActor
final class ProfileRepository: ObservableObject {
    private let client: SupabaseClient

    init(client: SupabaseClient = SupabaseClientProvider.shared) {
        self.client = client
    }

    func fetchCurrentProfile() async throws -> UserProfile {
        let userID = try await currentUserID()
        let profile: UserProfile = try await client
            .from("profiles")
            .select()
            .eq("id", value: userID.uuidString)
            .single()
            .execute()
            .value
        return profile
    }

    /// Upserts the profile row for the current user and stamps `onboarded_at` if not set.
    func saveOnboarding(_ draft: UserProfile) async throws -> UserProfile {
        let userID = try await currentUserID()
        var record = draft
        record.id = userID
        if record.onboardedAt == nil {
            record.onboardedAt = Date()
        }
        record.updatedAt = Date()
        let saved: UserProfile = try await client
            .from("profiles")
            .upsert(record)
            .select()
            .single()
            .execute()
            .value
        return saved
    }

    func updateProfile(_ profile: UserProfile) async throws -> UserProfile {
        let userID = try await currentUserID()
        var record = profile
        record.id = userID
        record.updatedAt = Date()
        let saved: UserProfile = try await client
            .from("profiles")
            .update(record)
            .eq("id", value: userID.uuidString)
            .select()
            .single()
            .execute()
            .value
        return saved
    }

    private func currentUserID() async throws -> UUID {
        try await client.auth.session.user.id
    }
}
