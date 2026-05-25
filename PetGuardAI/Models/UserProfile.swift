import Foundation

struct UserProfile: Codable, Equatable {
    var displayName: String
    var email: String
    var createdAt: Date

    init(
        displayName: String = "",
        email: String = "",
        createdAt: Date = Date()
    ) {
        self.displayName = displayName
        self.email = email
        self.createdAt = createdAt
    }
}

extension UserProfile {
    static let sample = UserProfile(
        displayName: "Alex",
        email: "alex@example.com"
    )
}
