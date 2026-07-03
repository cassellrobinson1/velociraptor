import Foundation

struct Essay: Codable, Identifiable, Equatable {
    let id: UUID
    let userID: UUID
    var title: String
    var prompt: String?
    var body: String
    var wordCount: Int
    var tags: [String]
    let createdAt: Date
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case title, prompt, body
        case wordCount = "word_count"
        case tags
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct EssayDraft: Encodable {
    let userID: UUID
    var title: String
    var prompt: String?
    var body: String
    var tags: [String]

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case title, prompt, body, tags
    }
}

struct EssayUpdate: Encodable {
    var title: String
    var prompt: String?
    var body: String
    var tags: [String]
}
