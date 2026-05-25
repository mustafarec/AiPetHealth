import Foundation

struct PetResponse: Decodable, Identifiable, Sendable {
    let id: String
    let name: String
    let species: String
    let breed: String?
    let ageYears: Int?
    let weightKg: Double?
    let photoURL: String?
    let notes: String?
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id, name, species, breed
        case ageYears = "age_years"
        case weightKg = "weight_kg"
        case photoURL = "photo_url"
        case notes
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct PetListResponse: Decodable, Sendable {
    let pets: [PetResponse]
    let total: Int
    let limit: Int
    let offset: Int
}

struct CreatePetRequest: Encodable, Sendable {
    let name: String
    let species: String
    let breed: String?
    let ageYears: Int?
    let weightKg: Double?
    let notes: String?

    enum CodingKeys: String, CodingKey {
        case name, species, breed
        case ageYears = "age_years"
        case weightKg = "weight_kg"
        case notes
    }
}

struct UpdatePetRequest: Encodable, Sendable {
    var name: String?
    var species: String?
    var breed: String?
    var ageYears: Int?
    var weightKg: Double?
    var notes: String?

    enum CodingKeys: String, CodingKey {
        case name, species, breed
        case ageYears = "age_years"
        case weightKg = "weight_kg"
        case notes
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(name, forKey: .name)
        try container.encodeIfPresent(species, forKey: .species)
        try container.encodeIfPresent(breed, forKey: .breed)
        try container.encodeIfPresent(ageYears, forKey: .ageYears)
        try container.encodeIfPresent(weightKg, forKey: .weightKg)
        try container.encodeIfPresent(notes, forKey: .notes)
    }
}
