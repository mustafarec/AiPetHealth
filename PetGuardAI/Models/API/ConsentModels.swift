import Foundation

struct CreateConsentEventRequest: Encodable, Sendable {
    let eventType: ConsentEventType
    let scope: String
    let clientVersion: String
    let platform: String

    enum CodingKeys: String, CodingKey {
        case eventType = "event_type"
        case scope
        case clientVersion = "client_version"
        case platform
    }
}

enum ConsentEventType: String, Encodable, Sendable {
    case granted
    case revoked
}

struct CreateConsentEventResponse: Decodable, Sendable {
    let consentEventId: String
    let eventType: String
    let scope: String
    let recordedAt: Date

    enum CodingKeys: String, CodingKey {
        case consentEventId = "consent_event_id"
        case eventType = "event_type"
        case scope
        case recordedAt = "recorded_at"
    }
}
