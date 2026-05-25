import XCTest
@testable import PetGuardAI

@MainActor
final class SubscriptionNegativeTests: XCTestCase {

    func testLoadOfferings_failure_setsErrorAndResetsLoading() async {
        let failingService = FailingSubscriptionService(mode: .offeringsFail(APIError.serviceUnavailable))
        let state = SubscriptionState(subscriptionService: failingService)

        await state.loadOfferings()

        XCTAssertFalse(state.isLoading)
        XCTAssertNotNil(state.purchaseError)
        XCTAssertTrue(state.offerings.isEmpty)
    }

    func testLoadOfferings_failure_keepsTierUnchanged() async {
        let failingService = FailingSubscriptionService(mode: .offeringsFail(APIError.networkError(underlying: URLError(.notConnectedToInternet))))
        let state = SubscriptionState(subscriptionService: failingService)
        XCTAssertEqual(state.currentTier, .free)

        await state.loadOfferings()

        XCTAssertEqual(state.currentTier, .free)
    }

    func testPurchase_failure_setsErrorAndResetsPurchasing() async {
        let failingService = FailingSubscriptionService(mode: .purchaseFails(SubscriptionError.purchaseFailed))
        let state = SubscriptionState(subscriptionService: failingService)

        let offering = SubscriptionOffering(
            id: "test", displayName: "Test", description: "D",
            price: 1, currencyCode: "USD", period: .monthly,
            entitlements: Entitlement.allCases
        )

        let result = await state.purchase(offering)

        XCTAssertFalse(result)
        XCTAssertFalse(state.isPurchasing)
        XCTAssertNotNil(state.purchaseError)
        XCTAssertEqual(state.currentTier, .free, "Tier should not change on failed purchase")
    }

    func testPurchase_returnsFalse_doesNotChangeTier() async {
        let failingService = FailingSubscriptionService(mode: .purchaseReturnsFalse)
        let state = SubscriptionState(subscriptionService: failingService)

        let offering = SubscriptionOffering(
            id: "test", displayName: "Test", description: "D",
            price: 1, currencyCode: "USD", period: .monthly,
            entitlements: Entitlement.allCases
        )

        let result = await state.purchase(offering)

        XCTAssertFalse(result)
        XCTAssertEqual(state.currentTier, .free, "Tier should not change when purchase returns false")
    }

    func testRestore_failure_setsErrorAndResetsLoading() async {
        let failingService = FailingSubscriptionService(mode: .restoreFails(SubscriptionError.restoreFailed))
        let state = SubscriptionState(subscriptionService: failingService)

        let result = await state.restorePurchases()

        XCTAssertFalse(result)
        XCTAssertFalse(state.isLoading)
        XCTAssertNotNil(state.purchaseError)
        XCTAssertEqual(state.currentTier, .free, "Tier should not change on failed restore")
    }

    func testRestore_returnsFalse_doesNotChangeTier() async {
        let failingService = FailingSubscriptionService(mode: .restoreReturnsFalse)
        let state = SubscriptionState(subscriptionService: failingService)

        let result = await state.restorePurchases()

        XCTAssertFalse(result)
        XCTAssertEqual(state.currentTier, .free, "Tier should not change when restore returns false")
    }

    func testLoadingFlag_alwaysResetAfterOperation() async {
        let failingService = FailingSubscriptionService(mode: .offeringsFail(APIError.serviceUnavailable))
        let state = SubscriptionState(subscriptionService: failingService)
        state.isLoading = true

        await state.loadOfferings()

        XCTAssertFalse(state.isLoading, "isLoading must be reset even on failure")
    }

    func testPurchasingFlag_alwaysResetAfterOperation() async {
        let failingService = FailingSubscriptionService(mode: .purchaseFails(SubscriptionError.purchaseFailed))
        let state = SubscriptionState(subscriptionService: failingService)
        state.isPurchasing = true

        let offering = SubscriptionOffering(
            id: "test", displayName: "Test", description: "D",
            price: 1, currencyCode: "USD", period: .monthly,
            entitlements: Entitlement.allCases
        )

        _ = await state.purchase(offering)

        XCTAssertFalse(state.isPurchasing, "isPurchasing must be reset even on failure")
    }

    func testHasEntitlement_freeUser_returnsFalseForAll() {
        let service = MockSubscriptionService(isSubscribed: false, freeAnalyses: 3)
        let state = SubscriptionState(subscriptionService: service)
        state.currentTier = .free

        for entitlement in Entitlement.allCases {
            XCTAssertFalse(state.hasEntitlement(entitlement))
        }
    }

    func testNeedsPaywall_quotaExhaustedAndFree_returnsTrue() {
        let service = MockSubscriptionService(isSubscribed: false, freeAnalyses: 0)
        let state = SubscriptionState(subscriptionService: service)
        state.freeAnalysesRemaining = 0
        state.currentTier = .free

        XCTAssertTrue(state.needsPaywall(for: .premiumAnalysis))
    }

    func testNeedsPaywall_premiumUser_returnsFalseAlways() {
        let service = MockSubscriptionService(isSubscribed: true, freeAnalyses: 0)
        let state = SubscriptionState(subscriptionService: service)
        state.currentTier = .premium

        for entitlement in Entitlement.allCases {
            XCTAssertFalse(state.needsPaywall(for: entitlement))
        }
    }
}
