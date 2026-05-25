import Foundation

struct ConsentRecord: Codable, Equatable {
    var mediaSharingConsented: Bool
    var consentedAt: Date?
    var revokedAt: Date?

    var isActive: Bool { mediaSharingConsented && consentedAt != nil }

    init(
        mediaSharingConsented: Bool = false,
        consentedAt: Date? = nil,
        revokedAt: Date? = nil
    ) {
        self.mediaSharingConsented = mediaSharingConsented
        self.consentedAt = consentedAt
        self.revokedAt = revokedAt
    }
}
