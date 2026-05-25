import Foundation

protocol AuthServiceProtocol: Sendable {
    var isAuthenticated: Bool { get async }
    var currentUserId: String? { get async }
    func signIn(email: String, password: String) async throws -> UserProfile
    func signUp(email: String, password: String, displayName: String) async throws -> UserProfile
    func signOut() async
    func deleteAccount() async throws
}
