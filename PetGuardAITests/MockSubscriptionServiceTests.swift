import XCTest
@testable import PetGuardAI

final class MockSubscriptionServiceTests: XCTestCase {

    func testFreeUser_hasNoEntitlements() async {
        let service = MockSubscriptionService(isSubscribed: false, freeAnalyses: 3)
        for entitlement in Entitlement.allCases {
            let has = await service.hasEntitlement(entitlement)
            XCTAssertFalse(has, "Free user should not have \(entitlement.rawValue)")
        }
    }

    func testSubscribedUser_hasAllEntitlements() async {
        let service = MockSubscriptionService(isSubscribed: true, freeAnalyses: 0)
        for entitlement in Entitlement.allCases {
            let has = await service.hasEntitlement(entitlement)
            XCTAssertTrue(has, "Premium user should have \(entitlement.rawValue)")
        }
    }

    func testLifetimeUser_hasAllEntitlements() async {
        let service = MockSubscriptionService(isSubscribed: false, isLifetime: true, freeAnalyses: 0)
        let subscribed = await service.isSubscribed
        XCTAssertTrue(subscribed)
        for entitlement in Entitlement.allCases {
            let has = await service.hasEntitlement(entitlement)
            XCTAssertTrue(has, "Lifetime user should have \(entitlement.rawValue)")
        }
    }

    func testFreeAnalysesRemaining_returnsInitialValue() async {
        let service = MockSubscriptionService(isSubscribed: false, freeAnalyses: 5)
        let remaining = await service.freeAnalysesRemaining()
        XCTAssertEqual(remaining, 5)
    }

    func testFreeAnalysesRemaining_whenSubscribed_returnsZero() async {
        let service = MockSubscriptionService(isSubscribed: true, freeAnalyses: 5)
        let remaining = await service.freeAnalysesRemaining()
        XCTAssertEqual(remaining, 0)
    }

    func testConsumeFreeAnalysis_decrements() async {
        let service = MockSubscriptionService(isSubscribed: false, freeAnalyses: 3)
        let before = await service.freeAnalysesRemaining()
        let consumed = await service.consumeFreeAnalysis()
        let after = await service.freeAnalysesRemaining()
        XCTAssertTrue(consumed)
        XCTAssertEqual(after, before - 1)
    }

    func testConsumeFreeAnalysis_exhaustsAfterThreeCalls() async {
        let service = MockSubscriptionService(isSubscribed: false, freeAnalyses: 2)

        let first = await service.consumeFreeAnalysis()
        let second = await service.consumeFreeAnalysis()
        let third = await service.consumeFreeAnalysis()

        XCTAssertTrue(first)
        XCTAssertTrue(second)
        XCTAssertFalse(third)

        let remaining = await service.freeAnalysesRemaining()
        XCTAssertEqual(remaining, 0)
    }

    func testConsumeFreeAnalysis_subscribedUser_alwaysSucceeds() async {
        let service = MockSubscriptionService(isSubscribed: true, freeAnalyses: 0)
        let consumed = await service.consumeFreeAnalysis()
        XCTAssertTrue(consumed)
    }

    func testPurchase_updatesSubscriptionState() async throws {
        let service = MockSubscriptionService(isSubscribed: false, freeAnalyses: 3)
        let offering = SubscriptionOffering(
            id: "test", displayName: "Test", description: "D",
            price: 1, currencyCode: "USD", period: .monthly,
            entitlements: Entitlement.allCases
        )

        let success = try await service.purchase(offering)
        XCTAssertTrue(success)

        let subscribed = await service.isSubscribed
        XCTAssertTrue(subscribed)
    }

    func testRestorePurchases_updatesSubscriptionState() async throws {
        let service = MockSubscriptionService(isSubscribed: false, freeAnalyses: 3)
        let success = try await service.restorePurchases()
        XCTAssertTrue(success)

        let subscribed = await service.isSubscribed
        XCTAssertTrue(subscribed)
    }

    func testFetchOfferings_returnsTwoPlans() async throws {
        let service = MockSubscriptionService(isSubscribed: false, freeAnalyses: 3)
        let offerings = try await service.fetchOfferings()
        XCTAssertEqual(offerings.count, 2)
        XCTAssertTrue(offerings.contains(where: { $0.period == .monthly }))
        XCTAssertTrue(offerings.contains(where: { $0.period == .yearly }))
    }

    func testFetchOfferings_allOfferingsHaveEntitlements() async throws {
        let service = MockSubscriptionService(isSubscribed: false, freeAnalyses: 3)
        let offerings = try await service.fetchOfferings()
        for offering in offerings {
            XCTAssertFalse(offering.entitlements.isEmpty)
        }
    }

    func testManageSubscriptionURL_isValid() {
        let service = MockSubscriptionService(isSubscribed: true, freeAnalyses: 0)
        let url = service.manageSubscriptionURL()
        XCTAssertNotNil(url)
        XCTAssertTrue(url?.absoluteString.contains("apps.apple.com") ?? false)
    }

    func testResetForTesting_restoresDefaults() async {
        let service = MockSubscriptionService(isSubscribed: true, freeAnalyses: 0)
        await service.resetForTesting()

        let subscribed = await service.isSubscribed
        let remaining = await service.freeAnalysesRemaining()
        XCTAssertFalse(subscribed)
        XCTAssertEqual(remaining, 3)
    }
}
