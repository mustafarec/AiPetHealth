import Foundation

actor MockAuthService: AuthServiceProtocol {
    private(set) var isAuthenticated: Bool = false
    private(set) var currentUserId: String? = nil

    func signIn(email: String, password: String) async throws -> UserProfile {
        try await Task.sleep(nanoseconds: 800_000_000)
        isAuthenticated = true
        currentUserId = UUID().uuidString
        return UserProfile.sample
    }

    func signUp(email: String, password: String, displayName: String) async throws -> UserProfile {
        try await Task.sleep(nanoseconds: 800_000_000)
        isAuthenticated = true
        currentUserId = UUID().uuidString
        return UserProfile(displayName: displayName, email: email)
    }

    func signOut() async {
        isAuthenticated = false
        currentUserId = nil
    }

    func deleteAccount() async throws {
        try await Task.sleep(nanoseconds: 500_000_000)
        isAuthenticated = false
        currentUserId = nil
    }
}
