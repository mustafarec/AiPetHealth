import Foundation

actor FailingSubscriptionService: SubscriptionServiceProtocol {
    enum FailureMode: Sendable {
        case offeringsFail(Error)
        case purchaseFails(Error)
        case purchaseReturnsFalse
        case restoreFails(Error)
        case restoreReturnsFalse
    }

    private let mode: FailureMode
    private var subscribed: Bool = false

    init(mode: FailureMode) {
        self.mode = mode
        self.subscribed = false
    }

    var isSubscribed: Bool {
        get async { subscribed }
    }

    var isLifetime: Bool {
        get async { false }
    }

    func fetchOfferings() async throws -> [SubscriptionOffering] {
        if case .offeringsFail(let error) = mode { throw error }
        return [
            SubscriptionOffering(
                id: "test_monthly",
                displayName: "Monthly",
                description: "Test plan",
                price: 4.99,
                currencyCode: "USD",
                period: .monthly,
                entitlements: Entitlement.allCases
            )
        ]
    }

    func purchase(_ offering: SubscriptionOffering) async throws -> Bool {
        switch mode {
        case .purchaseFails(let error): throw error
        case .purchaseReturnsFalse: return false
        default:
            subscribed = true
            return true
        }
    }

    func restorePurchases() async throws -> Bool {
        switch mode {
        case .restoreFails(let error): throw error
        case .restoreReturnsFalse: return false
        default:
            subscribed = true
            return true
        }
    }

    func manageSubscriptionURL() -> URL? {
        URL(string: "itms-apps://apps.apple.com/account/subscriptions")
    }

    func hasEntitlement(_ entitlement: Entitlement) async -> Bool {
        subscribed
    }

    func freeAnalysesRemaining() async -> Int {
        subscribed ? 0 : 3
    }

    func consumeFreeAnalysis() async -> Bool {
        true
    }
}
