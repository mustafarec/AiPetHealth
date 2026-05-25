import Foundation

actor MockPetService: PetServiceProtocol {
    private let simulatedDelay: UInt64 = 500_000_000

    private var mockPets: [PetResponse] = [
        PetResponse(
            id: "d5e6f7a8-b9c0-4d1e-2f3a-4b5c6d7e8f9a",
            name: "Buddy",
            species: "dog",
            breed: "Golden Retriever",
            ageYears: 4,
            weightKg: 30.0,
            photoURL: nil,
            notes: nil,
            createdAt: Date().addingTimeInterval(-86400 * 30),
            updatedAt: Date()
        ),
        PetResponse(
            id: "e6f7a8b9-c0d1-4e2f-3a4b-5c6d7e8f9a0b",
            name: "Luna",
            species: "cat",
            breed: "Siamese",
            ageYears: 2,
            weightKg: 4.5,
            photoURL: nil,
            notes: nil,
            createdAt: Date().addingTimeInterval(-86400 * 15),
            updatedAt: Date()
        ),
    ]

    func listPets(species: String?, limit: Int, offset: Int) async throws -> PetListResponse {
        try await Task.sleep(nanoseconds: simulatedDelay)
        let filtered = species.map { s in mockPets.filter { $0.species == s } } ?? mockPets
        return PetListResponse(pets: filtered, total: filtered.count, limit: limit, offset: offset)
    }

    func createPet(_ request: CreatePetRequest) async throws -> PetResponse {
        try await Task.sleep(nanoseconds: simulatedDelay)
        let pet = PetResponse(
            id: UUID().uuidString,
            name: request.name,
            species: request.species,
            breed: request.breed,
            ageYears: request.ageYears,
            weightKg: request.weightKg,
            photoURL: nil,
            notes: request.notes,
            createdAt: Date(),
            updatedAt: Date()
        )
        mockPets.append(pet)
        return pet
    }

    func updatePet(petId: String, _ request: UpdatePetRequest) async throws -> PetResponse {
        try await Task.sleep(nanoseconds: simulatedDelay)
        guard let index = mockPets.firstIndex(where: { $0.id == petId }) else {
            throw APIError.notFound
        }
        var pet = mockPets[index]
        if let name = request.name { pet = PetResponse(id: pet.id, name: name, species: pet.species, breed: pet.breed, ageYears: pet.ageYears, weightKg: pet.weightKg, photoURL: pet.photoURL, notes: pet.notes, createdAt: pet.createdAt, updatedAt: Date()) }
        mockPets[index] = pet
        return pet
    }

    func deletePet(petId: String) async throws {
        try await Task.sleep(nanoseconds: simulatedDelay)
        mockPets.removeAll { $0.id == petId }
    }
}
