import Foundation
import Supabase

@MainActor
final class ScholarshipRepository: ObservableObject {
    private let client: SupabaseClient

    init(client: SupabaseClient = SupabaseClientProvider.shared) {
        self.client = client
    }

    // MARK: - Matching

    struct MatchParams: Encodable {
        var p_limit: Int
    }

    func fetchMatches(limit: Int = 100) async throws -> [MatchedScholarship] {
        let params = MatchParams(p_limit: limit)
        let matches: [MatchedScholarship] = try await client
            .rpc("match_scholarships", params: params)
            .execute()
            .value
        return matches
    }

    // MARK: - Detail

    func fetchScholarship(id: UUID) async throws -> Scholarship {
        let s: Scholarship = try await client
            .from("scholarships")
            .select()
            .eq("id", value: id.uuidString)
            .single()
            .execute()
            .value
        return s
    }

    func fetchCriteria(for scholarshipID: UUID) async throws -> [ScholarshipCriterion] {
        let rows: [ScholarshipCriterion] = try await client
            .from("scholarship_criteria")
            .select()
            .eq("scholarship_id", value: scholarshipID.uuidString)
            .execute()
            .value
        return rows
    }

    // MARK: - Favorites tab feed

    func fetchFavorites() async throws -> [MatchedScholarship] {
        // Favorites need not obey match criteria; we join user_scholarship_state -> scholarships.
        struct Row: Decodable {
            let favorited_at: Date?
            let viewed_at: Date?
            let submitted_at: Date?
            let scholarships: Scholarship
        }
        let userID = try await client.auth.session.user.id
        let rows: [Row] = try await client
            .from("user_scholarship_state")
            .select("favorited_at, viewed_at, submitted_at, scholarships(*)")
            .eq("user_id", value: userID.uuidString)
            .not("favorited_at", operator: .is, value: "null")
            .order("favorited_at", ascending: false)
            .execute()
            .value

        return rows.map { row in
            let s = row.scholarships
            return MatchedScholarship(
                id: s.id, name: s.name, provider: s.provider, description: s.description,
                amountMin: s.amountMin, amountMax: s.amountMax, deadline: s.deadline,
                applicationURL: s.applicationURL, matchScore: 0,
                viewedAt: row.viewed_at, submittedAt: row.submitted_at,
                favoritedAt: row.favorited_at
            )
        }
    }

    // MARK: - Interaction state mutations

    func markViewed(scholarshipID: UUID) async throws {
        try await upsertInteraction(
            scholarshipID: scholarshipID,
            fields: ["viewed_at": Date().iso8601String]
        )
    }

    func toggleFavorite(scholarshipID: UUID, currentlyFavorited: Bool) async throws {
        let value: String? = currentlyFavorited ? nil : Date().iso8601String
        try await upsertInteraction(
            scholarshipID: scholarshipID,
            fields: ["favorited_at": value ?? NSNull() as Any]
        )
    }

    func markSubmitted(scholarshipID: UUID, submitted: Bool) async throws {
        let value: Any = submitted ? Date().iso8601String : NSNull()
        try await upsertInteraction(
            scholarshipID: scholarshipID,
            fields: ["submitted_at": value]
        )
    }

    private func upsertInteraction(scholarshipID: UUID, fields: [String: Any]) async throws {
        let userID = try await client.auth.session.user.id
        var payload: [String: AnyJSON] = [
            "user_id": .string(userID.uuidString),
            "scholarship_id": .string(scholarshipID.uuidString)
        ]
        for (k, v) in fields {
            if v is NSNull { payload[k] = .null }
            else if let s = v as? String { payload[k] = .string(s) }
        }
        try await client
            .from("user_scholarship_state")
            .upsert(payload, onConflict: "user_id,scholarship_id")
            .execute()
    }
}

private extension Date {
    var iso8601String: String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.string(from: self)
    }
}
