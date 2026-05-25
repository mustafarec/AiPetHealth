import Foundation

actor MockClinicService: ClinicServiceProtocol {
    private let simulatedDelay: UInt64 = 1_000_000_000

    func searchNearbyClinics(latitude: Double, longitude: Double, radiusKm: Double) async throws -> [VeterinaryClinic] {
        try await Task.sleep(nanoseconds: simulatedDelay)
        return VeterinaryClinic.samples
    }

    func getClinicDetails(clinicId: UUID) async throws -> VeterinaryClinic {
        try await Task.sleep(nanoseconds: 500_000_000)
        return VeterinaryClinic.samples.first { $0.id == clinicId }
            ?? VeterinaryClinic.samples[0]
    }
}
