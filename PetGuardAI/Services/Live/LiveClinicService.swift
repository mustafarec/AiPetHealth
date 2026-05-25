import Foundation

actor LiveClinicService: ClinicServiceProtocol {
    // TODO: Integrate with Google Places API or similar for real clinic data
    // TODO: Add caching layer for recently searched locations
    // TODO: Consider using MapKit local search as fallback

    private let apiClient: APIClientProtocol

    init(apiClient: APIClientProtocol) {
        self.apiClient = apiClient
    }

    func searchNearbyClinics(latitude: Double, longitude: Double, radiusKm: Double) async throws -> [VeterinaryClinic] {
        fatalError("TODO: Implement LiveClinicService.searchNearbyClinics — needs Places API integration")
    }

    func getClinicDetails(clinicId: UUID) async throws -> VeterinaryClinic {
        fatalError("TODO: Implement LiveClinicService.getClinicDetails — needs Places API integration")
    }
}
