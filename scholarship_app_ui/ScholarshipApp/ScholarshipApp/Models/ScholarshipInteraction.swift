import Foundation

struct ScholarshipInteraction: Codable, Equatable {
    let userID: UUID
    let scholarshipID: UUID
    var viewedAt: Date?
    var submittedAt: Date?
    var favoritedAt: Date?
    var notes: String?
    var updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case scholarshipID = "scholarship_id"
        case viewedAt = "viewed_at"
        case submittedAt = "submitted_at"
        case favoritedAt = "favorited_at"
        case notes
        case updatedAt = "updated_at"
    }

    var isFavorited: Bool { favoritedAt != nil }
    var isSubmitted: Bool { submittedAt != nil }
    var isViewed: Bool    { viewedAt != nil }
}
