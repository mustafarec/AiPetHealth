import Foundation

actor MockSubscriptionService: SubscriptionServiceProtocol {
    private var subscribed: Bool
    private var lifetime: Bool
    private var remainingFreeAnalyses: Int

    private let fullEntitlements: Set<Entitlement> = Set(Entitlement.allCases)
    private let freeEntitlements: Set<Entitlement> = []

    #if DEBUG
    var isSimulatingPurchaseSuccess: Bool = true
    #endif

    init(
        isSubscribed: Bool = false,
        isLifetime: Bool = false,
        freeAnalyses: Int = 3
    ) {
        self.subscribed = isSubscribed
        self.lifetime = isLifetime
        self.remainingFreeAnalyses = freeAnalyses
    }

    var isSubscribed: Bool {
        get async { subscribed || lifetime }
    }

    var isLifetime: Bool {
        get async { lifetime }
    }

    func fetchOfferings() async throws -> [SubscriptionOffering] {
        try await Task.sleep(nanoseconds: 500_000_000)
        return [
            SubscriptionOffering(
                id: "monthly_premium",
                displayName: "Premium Monthly",
                description: "Full access to AI triage, unlimited history, and training plans",
                price: 4.99,
                currencyCode: "USD",
                period: .monthly,
                entitlements: Entitlement.allCases
            ),
            SubscriptionOffering(
                id: "yearly_premium",
                displayName: "Premium Yearly",
                description: "Everything in Monthly, save 33%",
                price: 39.99,
                currencyCode: "USD",
                period: .yearly,
                entitlements: Entitlement.allCases
            ),
        ]
    }

    func purchase(_ offering: SubscriptionOffering) async throws -> Bool {
        try await Task.sleep(nanoseconds: 1_000_000_000)

        #if DEBUG
        guard isSimulatingPurchaseSuccess else {
            throw SubscriptionError.purchaseFailed
        }
        #endif

        subscribed = true
        return true
    }

    func restorePurchases() async throws -> Bool {
        try await Task.sleep(nanoseconds: 500_000_000)

        #if DEBUG
        guard isSimulatingPurchaseSuccess else {
            throw SubscriptionError.restoreFailed
        }
        #endif

        subscribed = true
        return true
    }

    func manageSubscriptionURL() -> URL? {
        URL(string: "itms-apps://apps.apple.com/account/subscriptions")
    }

    func hasEntitlement(_ entitlement: Entitlement) async -> Bool {
        if subscribed || lifetime { return fullEntitlements.contains(entitlement) }
        return freeEntitlements.contains(entitlement)
    }

    func freeAnalysesRemaining() async -> Int {
        if subscribed || lifetime { return 0 }
        return remainingFreeAnalyses
    }

    func consumeFreeAnalysis() async -> Bool {
        if await isSubscribed { return true }
        guard remainingFreeAnalyses > 0 else { return false }
        remainingFreeAnalyses -= 1
        return true
    }

    func resetForTesting() {
        subscribed = false
        lifetime = false
        remainingFreeAnalyses = 3
    }
}

enum SubscriptionError: LocalizedError {
    case purchaseFailed
    case restoreFailed
    case productNotFound
    case notAvailable

    var errorDescription: String? {
        switch self {
        case .purchaseFailed: return "Purchase could not be completed. Please try again."
        case .restoreFailed: return "Unable to restore purchases. Please try again."
        case .productNotFound: return "Subscription product not found in the store."
        case .notAvailable: return "Subscriptions are not available at this time."
        }
    }
}
