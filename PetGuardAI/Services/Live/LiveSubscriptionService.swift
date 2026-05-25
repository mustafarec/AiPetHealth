import Foundation

actor LiveSubscriptionService: SubscriptionServiceProtocol {
    // TODO: Replace with RevenueCat Purchases SDK integration
    // TODO: Map RevenueCat entitlements to PetGuard Entitlement enum
    // TODO: Implement proper purchase verification via backend
    // TODO: Handle StoreKit 2 transaction listening
    // TODO: Add subscription status change notifications

    private var subscribed: Bool = false
    private var lifetime: Bool = false
    private var remainingFreeAnalyses: Int = 3

    var isSubscribed: Bool {
        get async { subscribed || lifetime }
    }

    var isLifetime: Bool {
        get async { lifetime }
    }

    func fetchOfferings() async throws -> [SubscriptionOffering] {
        // TODO: RevenueCat: Purchases.shared.getOfferings()
        fatalError("TODO: Integrate RevenueCat for fetchOfferings")
    }

    func purchase(_ offering: SubscriptionOffering) async throws -> Bool {
        // TODO: RevenueCat: Purchases.shared.purchase(package:)
        fatalError("TODO: Integrate RevenueCat for purchase")
    }

    func restorePurchases() async throws -> Bool {
        // TODO: RevenueCat: Purchases.shared.restorePurchases()
        fatalError("TODO: Integrate RevenueCat for restorePurchases")
    }

    func manageSubscriptionURL() -> URL? {
        URL(string: "itms-apps://apps.apple.com/account/subscriptions")
    }

    func hasEntitlement(_ entitlement: Entitlement) async -> Bool {
        // TODO: RevenueCat: check CustomerInfo.entitlements
        if subscribed || lifetime { return true }
        return false
    }

    func freeAnalysesRemaining() async -> Int {
        if await isSubscribed { return 0 }
        return remainingFreeAnalyses
    }

    func consumeFreeAnalysis() async -> Bool {
        if await isSubscribed { return true }
        guard remainingFreeAnalyses > 0 else { return false }
        remainingFreeAnalyses -= 1
        // TODO: Persist free usage count to UserDefaults or backend
        return true
    }
}
