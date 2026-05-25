import Foundation

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var consentRecord: ConsentRecord = ConsentRecord()
    @Published var isDeleting: Bool = false
    @Published var showDeleteConfirmation: Bool = false

    private let authService: AuthServiceProtocol
    private let subscriptionService: SubscriptionServiceProtocol

    // TODO: Persist consent preferences to UserDefaults or Keychain

    init(
        authService: AuthServiceProtocol = MockAuthService(),
        subscriptionService: SubscriptionServiceProtocol = MockSubscriptionService()
    ) {
        self.authService = authService
        self.subscriptionService = subscriptionService
    }

    func grantMediaConsent() {
        consentRecord = ConsentRecord(mediaSharingConsented: true, consentedAt: Date())
    }

    func revokeMediaConsent() {
        consentRecord = ConsentRecord(mediaSharingConsented: false, revokedAt: Date())
    }

    var canShareMedia: Bool { consentRecord.isActive }

    func deleteAccount() async -> Bool {
        isDeleting = true
        defer { isDeleting = false }

        do {
            try await authService.deleteAccount()
            return true
        } catch {
            return false
        }
    }

    func restorePurchases() async -> Bool {
        do {
            return try await subscriptionService.restorePurchases()
        } catch {
            return false
        }
    }
}
