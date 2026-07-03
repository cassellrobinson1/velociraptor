import Foundation

struct Scholarship: Codable, Identifiable, Hashable {
    let id: UUID
    let name: String
    let provider: String?
    let description: String?
    let amountMin: Decimal?
    let amountMax: Decimal?
    let deadline: Date?
    let applicationURL: String
    let source: String
    let sourceRef: String?
    let active: Bool
    let createdAt: Date?
    let updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, name, provider, description
        case amountMin = "amount_min"
        case amountMax = "amount_max"
        case deadline
        case applicationURL = "application_url"
        case source
        case sourceRef = "source_ref"
        case active
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    var amountDisplay: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 0
        switch (amountMin, amountMax) {
        case let (.some(lo), .some(hi)) where lo != hi:
            let l = formatter.string(from: lo as NSDecimalNumber) ?? "$?"
            let h = formatter.string(from: hi as NSDecimalNumber) ?? "$?"
            return "\(l) – \(h)"
        case let (_, .some(hi)):
            return formatter.string(from: hi as NSDecimalNumber) ?? "$?"
        case let (.some(lo), _):
            return formatter.string(from: lo as NSDecimalNumber) ?? "$?"
        default:
            return "Amount varies"
        }
    }

    var deadlineDisplay: String {
        guard let d = deadline else { return "Rolling" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: d)
    }

    var daysUntilDeadline: Int? {
        guard let d = deadline else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: d).day
    }
}

/// Result row from the `match_scholarships` RPC. Extends the base fields
/// with per-user interaction state and the match score.
struct MatchedScholarship: Codable, Identifiable, Hashable {
    let id: UUID
    let name: String
    let provider: String?
    let description: String?
    let amountMin: Decimal?
    let amountMax: Decimal?
    let deadline: Date?
    let applicationURL: String
    let matchScore: Int
    let viewedAt: Date?
    let submittedAt: Date?
    let favoritedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, name, provider, description
        case amountMin = "amount_min"
        case amountMax = "amount_max"
        case deadline
        case applicationURL = "application_url"
        case matchScore = "match_score"
        case viewedAt = "viewed_at"
        case submittedAt = "submitted_at"
        case favoritedAt = "favorited_at"
    }

    var isViewed: Bool { viewedAt != nil }
    var isSubmitted: Bool { submittedAt != nil }
    var isFavorited: Bool { favoritedAt != nil }

    /// Adapts into a `Scholarship` for detail screens.
    var asScholarship: Scholarship {
        Scholarship(
            id: id, name: name, provider: provider, description: description,
            amountMin: amountMin, amountMax: amountMax, deadline: deadline,
            applicationURL: applicationURL,
            source: "matched", sourceRef: nil, active: true,
            createdAt: nil, updatedAt: nil
        )
    }
}
