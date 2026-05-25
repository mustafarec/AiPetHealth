import Foundation

struct ClinicListResponse: Decodable, Sendable {
    let clinics: [ClinicResponse]
    let searchCenter: SearchCenter
    let total: Int

    enum CodingKeys: String, CodingKey {
        case clinics
        case searchCenter = "search_center"
        case total
    }
}

struct ClinicResponse: Decodable, Identifiable, Sendable {
    let id: String
    let name: String
    let address: String?
    let phoneNumber: String?
    let latitude: Double
    let longitude: Double
    let rating: Double?
    let totalRatings: Int?
    let distanceKm: Double
    let isEmergency: Bool?
    let openingHours: String?
    let isOpenNow: Bool?
    let placeId: String?

    enum CodingKeys: String, CodingKey {
        case id, name, address
        case phoneNumber = "phone_number"
        case latitude, longitude, rating
        case totalRatings = "total_ratings"
        case distanceKm = "distance_km"
        case isEmergency = "is_emergency"
        case openingHours = "opening_hours"
        case isOpenNow = "is_open_now"
        case placeId = "place_id"
    }
}

struct SearchCenter: Decodable, Sendable {
    let lat: Double
    let lng: Double
}
