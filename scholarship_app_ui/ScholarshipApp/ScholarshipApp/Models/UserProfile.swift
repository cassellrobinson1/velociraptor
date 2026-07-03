import Foundation

enum DegreeLevel: String, Codable, CaseIterable, Identifiable {
    case highSchool = "high_school"
    case associate
    case bachelor
    case master
    case doctorate
    case professional
    case certificate
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .highSchool: return "High School"
        case .associate: return "Associate"
        case .bachelor: return "Bachelor's"
        case .master: return "Master's"
        case .doctorate: return "Doctorate"
        case .professional: return "Professional"
        case .certificate: return "Certificate"
        case .other: return "Other"
        }
    }
}

enum Gender: String, Codable, CaseIterable, Identifiable {
    case female
    case male
    case nonbinary
    case other
    case preferNotToSay = "prefer_not_to_say"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .female: return "Female"
        case .male: return "Male"
        case .nonbinary: return "Non-binary"
        case .other: return "Other"
        case .preferNotToSay: return "Prefer not to say"
        }
    }
}

enum IncomeBracket: String, Codable, CaseIterable, Identifiable {
    case under25k = "under_25k"
    case bracket25k50k = "25k_50k"
    case bracket50k75k = "50k_75k"
    case bracket75k100k = "75k_100k"
    case bracket100k150k = "100k_150k"
    case bracket150kPlus = "150k_plus"
    case preferNotToSay = "prefer_not_to_say"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .under25k: return "Under $25,000"
        case .bracket25k50k: return "$25,000 – $50,000"
        case .bracket50k75k: return "$50,000 – $75,000"
        case .bracket75k100k: return "$75,000 – $100,000"
        case .bracket100k150k: return "$100,000 – $150,000"
        case .bracket150kPlus: return "$150,000+"
        case .preferNotToSay: return "Prefer not to say"
        }
    }
}

struct UserProfile: Codable, Identifiable, Equatable {
    var id: UUID
    var firstName: String?
    var lastName: String?
    var city: String?
    var state: String?
    var birthDate: Date?
    var gender: Gender?
    var ethnicities: [String]
    var degreeLevel: DegreeLevel?
    var degreeField: String?
    var school: String?
    var gpa: Double?
    var householdIncomeBracket: IncomeBracket?
    var sports: [String]
    var extracurriculars: [String]
    var firstGenCollege: Bool
    var veteranStatus: Bool
    var disabilityStatus: Bool
    var notes: String?
    var onboardedAt: Date?
    var createdAt: Date
    var updatedAt: Date

    var isOnboarded: Bool { onboardedAt != nil }
    var displayName: String {
        [firstName, lastName]
            .compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    enum CodingKeys: String, CodingKey {
        case id
        case firstName = "first_name"
        case lastName = "last_name"
        case city
        case state
        case birthDate = "birth_date"
        case gender
        case ethnicities
        case degreeLevel = "degree_level"
        case degreeField = "degree_field"
        case school
        case gpa
        case householdIncomeBracket = "household_income_bracket"
        case sports
        case extracurriculars
        case firstGenCollege = "first_gen_college"
        case veteranStatus = "veteran_status"
        case disabilityStatus = "disability_status"
        case notes
        case onboardedAt = "onboarded_at"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

extension UserProfile {
    static func empty(id: UUID) -> UserProfile {
        UserProfile(
            id: id,
            firstName: nil, lastName: nil,
            city: nil, state: nil,
            birthDate: nil, gender: nil,
            ethnicities: [],
            degreeLevel: nil, degreeField: nil, school: nil,
            gpa: nil, householdIncomeBracket: nil,
            sports: [], extracurriculars: [],
            firstGenCollege: false,
            veteranStatus: false,
            disabilityStatus: false,
            notes: nil,
            onboardedAt: nil,
            createdAt: Date(),
            updatedAt: Date()
        )
    }
}
