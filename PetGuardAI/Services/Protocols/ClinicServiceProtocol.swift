import Foundation
import MapKit

protocol ClinicServiceProtocol: Sendable {
    func searchNearbyClinics(latitude: Double, longitude: Double, radiusKm: Double) async throws -> [VeterinaryClinic]
    func getClinicDetails(clinicId: UUID) async throws -> VeterinaryClinic
}
