import Foundation

protocol PetServiceProtocol: Sendable {
    func listPets(species: String?, limit: Int, offset: Int) async throws -> PetListResponse
    func createPet(_ request: CreatePetRequest) async throws -> PetResponse
    func updatePet(petId: String, _ request: UpdatePetRequest) async throws -> PetResponse
    func deletePet(petId: String) async throws
}
