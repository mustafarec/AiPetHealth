import Foundation

enum Species: String, Codable, CaseIterable, Identifiable {
    case dog
    case cat

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dog: return "Dog"
        case .cat: return "Cat"
        }
    }
}

struct Pet: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var species: Species
    var breed: String
    var age: Int
    var weightInKg: Double
    var photoData: Data?
    var notes: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        species: Species,
        breed: String = "",
        age: Int = 0,
        weightInKg: Double = 0,
        photoData: Data? = nil,
        notes: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.species = species
        self.breed = breed
        self.age = age
        self.weightInKg = weightInKg
        self.photoData = photoData
        self.notes = notes
        self.createdAt = createdAt
    }
}

extension Pet {
    static let sampleDog = Pet(
        name: "Buddy",
        species: .dog,
        breed: "Golden Retriever",
        age: 4,
        weightInKg: 30
    )

    static let sampleCat = Pet(
        name: "Luna",
        species: .cat,
        breed: "Siamese",
        age: 2,
        weightInKg: 4.5
    )
}
