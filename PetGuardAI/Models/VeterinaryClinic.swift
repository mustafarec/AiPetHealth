import Foundation
import MapKit

struct VeterinaryClinic: Identifiable, Codable, Equatable {
    let id: UUID
    let name: String
    let address: String
    let phoneNumber: String
    let latitude: Double
    let longitude: Double
    let rating: Double
    let distanceInKm: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

extension VeterinaryClinic {
    static let samples: [VeterinaryClinic] = [
        VeterinaryClinic(
            id: UUID(),
            name: "City Paws Animal Hospital",
            address: "123 Main St, Anytown",
            phoneNumber: "+1-555-0100",
            latitude: 37.7749,
            longitude: -122.4194,
            rating: 4.7,
            distanceInKm: 1.2
        ),
        VeterinaryClinic(
            id: UUID(),
            name: "Happy Tails Veterinary Clinic",
            address: "456 Oak Ave, Anytown",
            phoneNumber: "+1-555-0101",
            latitude: 37.7790,
            longitude: -122.4140,
            rating: 4.5,
            distanceInKm: 2.8
        ),
        VeterinaryClinic(
            id: UUID(),
            name: "Emergency Pet Care Center",
            address: "789 Elm Blvd, Anytown",
            phoneNumber: "+1-555-0102",
            latitude: 37.7700,
            longitude: -122.4250,
            rating: 4.9,
            distanceInKm: 3.5
        ),
    ]
}
