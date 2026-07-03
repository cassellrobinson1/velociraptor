import Foundation
import Supabase

@MainActor
final class EssayRepository: ObservableObject {
    private let client: SupabaseClient

    init(client: SupabaseClient = SupabaseClientProvider.shared) {
        self.client = client
    }

    func fetchEssays() async throws -> [Essay] {
        let userID = try await client.auth.session.user.id
        let essays: [Essay] = try await client
            .from("essays")
            .select()
            .eq("user_id", value: userID.uuidString)
            .order("updated_at", ascending: false)
            .execute()
            .value
        return essays
    }

    func create(title: String, prompt: String?, body: String, tags: [String]) async throws -> Essay {
        let userID = try await client.auth.session.user.id
        let draft = EssayDraft(userID: userID, title: title, prompt: prompt, body: body, tags: tags)
        let saved: Essay = try await client
            .from("essays")
            .insert(draft)
            .select()
            .single()
            .execute()
            .value
        return saved
    }

    func update(id: UUID, title: String, prompt: String?, body: String, tags: [String]) async throws -> Essay {
        let update = EssayUpdate(title: title, prompt: prompt, body: body, tags: tags)
        let saved: Essay = try await client
            .from("essays")
            .update(update)
            .eq("id", value: id.uuidString)
            .select()
            .single()
            .execute()
            .value
        return saved
    }

    func delete(id: UUID) async throws {
        try await client
            .from("essays")
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
    }
}
