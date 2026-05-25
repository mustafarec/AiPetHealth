import Foundation

actor FailingClinicService: ClinicServiceProtocol {
    enum FailureMode: Sendable {
        case searchFails(Error)
        case detailsFails(Error)
        case emptyResults
    }

    private let mode: FailureMode

    init(mode: FailureMode) {
        self.mode = mode
    }

    func searchNearbyClinics(latitude: Double, longitude: Double, radiusKm: Double) async throws -> [VeterinaryClinic] {
        switch mode {
        case .searchFails(let error): throw error
        case .emptyResults: return []
        case .detailsFails: return VeterinaryClinic.samples
        }
    }

    func getClinicDetails(clinicId: UUID) async throws -> VeterinaryClinic {
        if case .detailsFails(let error) = mode { throw error }
        return VeterinaryClinic.samples.first { $0.id == clinicId } ?? VeterinaryClinic.samples[0]
    }
}
