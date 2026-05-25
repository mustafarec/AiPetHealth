import Foundation

actor LiveAuthService: AuthServiceProtocol {
    // TODO: Integrate with backend auth API (Firebase Auth / Supabase / custom)
    // TODO: Store tokens securely in Keychain
    // TODO: Implement token refresh flow

    private let apiClient: APIClientProtocol

    var isAuthenticated: Bool = false
    var currentUserId: String? = nil

    init(apiClient: APIClientProtocol) {
        self.apiClient = apiClient
    }

    func signIn(email: String, password: String) async throws -> UserProfile {
        fatalError("TODO: Implement LiveAuthService.signIn — needs backend auth integration")
    }

    func signUp(email: String, password: String, displayName: String) async throws -> UserProfile {
        fatalError("TODO: Implement LiveAuthService.signUp — needs backend auth integration")
    }

    func signOut() async {
        // TODO: Invalidate tokens, clear Keychain
        isAuthenticated = false
        currentUserId = nil
    }

    func deleteAccount() async throws {
        fatalError("TODO: Implement LiveAuthService.deleteAccount — needs backend integration")
    }
}
