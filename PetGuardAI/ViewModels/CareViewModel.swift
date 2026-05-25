import Foundation
import MapKit

@MainActor
final class CareViewModel: ObservableObject {
    @Published var clinics: [VeterinaryClinic] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var region: MKCoordinateRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )

    private let clinicService: ClinicServiceProtocol

    init(clinicService: ClinicServiceProtocol = MockClinicService()) {
        self.clinicService = clinicService
    }

    func fetchNearbyClinics() {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                let results = try await clinicService.searchNearbyClinics(
                    latitude: region.center.latitude,
                    longitude: region.center.longitude,
                    radiusKm: 10
                )
                clinics = results
                isLoading = false
            } catch {
                errorMessage = error.localizedDescription
                isLoading = false
            }
        }
    }

    func callClinic(_ clinic: VeterinaryClinic) {
        guard let url = URL(string: "tel://\(clinic.phoneNumber.replacingOccurrences(of: " ", with: ""))") else { return }
        UIApplication.shared.open(url)
    }

    func openInMaps(_ clinic: VeterinaryClinic) {
        let placemark = MKPlacemark(coordinate: clinic.coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = clinic.name
        mapItem.openInMaps()
    }
}
