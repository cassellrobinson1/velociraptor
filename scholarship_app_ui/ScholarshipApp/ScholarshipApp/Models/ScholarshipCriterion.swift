import Foundation

enum CriterionType: String, Codable {
    case minGPA = "min_gpa"
    case maxHouseholdIncome = "max_household_income"
    case allowedStates = "allowed_states"
    case allowedDegreeLevels = "allowed_degree_levels"
    case allowedDegreeFields = "allowed_degree_fields"
    case allowedGenders = "allowed_genders"
    case allowedEthnicities = "allowed_ethnicities"
    case requiredSports = "required_sports"
    case requiredExtracurriculars = "required_extracurriculars"
    case firstGenOnly = "first_gen_only"
    case veteranOnly = "veteran_only"
    case disabilityOnly = "disability_only"
    case minAge = "min_age"
    case maxAge = "max_age"
}

struct ScholarshipCriterion: Codable, Identifiable, Hashable {
    let id: UUID
    let scholarshipID: UUID
    let criterionType: CriterionType
    let criterionValue: AnyCodable

    enum CodingKeys: String, CodingKey {
        case id
        case scholarshipID = "scholarship_id"
        case criterionType = "criterion_type"
        case criterionValue = "criterion_value"
    }

    /// Human-readable description for detail view.
    var display: String {
        switch criterionType {
        case .minGPA:
            let v = criterionValue.dictionaryValue?["value"]?.stringValue ?? "?"
            return "Minimum GPA: \(v)"
        case .maxHouseholdIncome:
            return "Household income under the specified cap"
        case .allowedStates:
            return "Residents of: \(criterionValue.arrayValue?.compactMap(\.stringValue).joined(separator: ", ") ?? "listed states")"
        case .allowedDegreeLevels:
            return "Degree level: \(criterionValue.arrayValue?.compactMap(\.stringValue).joined(separator: ", ") ?? "")"
        case .allowedDegreeFields:
            return "Field of study: \(criterionValue.arrayValue?.compactMap(\.stringValue).joined(separator: ", ") ?? "")"
        case .allowedGenders:
            return "Gender: \(criterionValue.arrayValue?.compactMap(\.stringValue).joined(separator: ", ") ?? "")"
        case .allowedEthnicities:
            return "Ethnicities: \(criterionValue.arrayValue?.compactMap(\.stringValue).joined(separator: ", ") ?? "")"
        case .requiredSports:
            return "Sport participation: \(criterionValue.arrayValue?.compactMap(\.stringValue).joined(separator: ", ") ?? "")"
        case .requiredExtracurriculars:
            return "Extracurricular: \(criterionValue.arrayValue?.compactMap(\.stringValue).joined(separator: ", ") ?? "")"
        case .firstGenOnly: return "First-generation college student"
        case .veteranOnly:  return "Military veteran"
        case .disabilityOnly: return "Applicants with a documented disability"
        case .minAge:
            let v = criterionValue.dictionaryValue?["value"]?.stringValue ?? "?"
            return "Minimum age: \(v)"
        case .maxAge:
            let v = criterionValue.dictionaryValue?["value"]?.stringValue ?? "?"
            return "Maximum age: \(v)"
        }
    }
}

/// Minimal type-erased JSON value so we can decode `jsonb` criterion values
/// without knowing the shape at compile time.
enum AnyCodable: Codable, Hashable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case array([AnyCodable])
    case dictionary([String: AnyCodable])
    case null

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null; return }
        if let v = try? c.decode(Bool.self)   { self = .bool(v);   return }
        if let v = try? c.decode(Int.self)    { self = .int(v);    return }
        if let v = try? c.decode(Double.self) { self = .double(v); return }
        if let v = try? c.decode(String.self) { self = .string(v); return }
        if let v = try? c.decode([AnyCodable].self) { self = .array(v); return }
        if let v = try? c.decode([String: AnyCodable].self) { self = .dictionary(v); return }
        throw DecodingError.typeMismatch(
            AnyCodable.self,
            .init(codingPath: decoder.codingPath, debugDescription: "Unsupported JSON value")
        )
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null:            try c.encodeNil()
        case .bool(let v):     try c.encode(v)
        case .int(let v):      try c.encode(v)
        case .double(let v):   try c.encode(v)
        case .string(let v):   try c.encode(v)
        case .array(let v):    try c.encode(v)
        case .dictionary(let v): try c.encode(v)
        }
    }

    var stringValue: String? { if case let .string(v) = self { return v } else { return nil } }
    var arrayValue: [AnyCodable]? { if case let .array(v) = self { return v } else { return nil } }
    var dictionaryValue: [String: AnyCodable]? { if case let .dictionary(v) = self { return v } else { return nil } }
}
