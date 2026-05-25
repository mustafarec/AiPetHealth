import XCTest
@testable import PetGuardAI

final class SubscriptionTests: XCTestCase {

    func makeService(isSubscribed: Bool = false, freeAnalyses: Int = 3) -> MockSubscriptionService {
        MockSubscriptionService(isSubscribed: isSubscribed, freeAnalyses: freeAnalyses)
    }

    func makeState(service: MockSubscriptionService) async -> SubscriptionState {
        await MainActor.run {
            SubscriptionState(subscriptionService: service)
        }
    }

    @MainActor
    func testSubscriptionState_initialTier_isFree() {
        let state = SubscriptionState(subscriptionService: makeService())
        XCTAssertEqual(state.currentTier, .free)
    }

    @MainActor
    func testSubscriptionState_initialFreeAnalyses_isThree() {
        let state = SubscriptionState(subscriptionService: makeService())
        XCTAssertEqual(state.freeAnalysesRemaining, 3)
        XCTAssertEqual(state.freeAnalysesTotal, 3)
    }

    @MainActor
    func testSubscriptionState_hasUnlimitedAnalyses_whenSubscribed_returnsTrue() {
        let state = SubscriptionState(subscriptionService: makeService())
        state.currentTier = .premium
        XCTAssertTrue(state.hasUnlimitedAnalyses)
    }

    @MainActor
    func testSubscriptionState_hasUnlimitedAnalyses_whenFreeHasRemaining_returnsTrue() {
        let state = SubscriptionState(subscriptionService: makeService())
        state.freeAnalysesRemaining = 2
        XCTAssertTrue(state.hasUnlimitedAnalyses)
    }

    @MainActor
    func testSubscriptionState_hasUnlimitedAnalyses_whenFreeExhausted_returnsFalse() {
        let state = SubscriptionState(subscriptionService: makeService())
        state.freeAnalysesRemaining = 0
        state.currentTier = .free
        XCTAssertFalse(state.hasUnlimitedAnalyses)
    }

    @MainActor
    func testSubscriptionState_consumeFreeAnalysis_decrementsCount() {
        let state = SubscriptionState(subscriptionService: makeService())
        let initial = state.freeAnalysesRemaining
        let consumed = state.consumeFreeAnalysis()
        XCTAssertTrue(consumed)
        XCTAssertEqual(state.freeAnalysesRemaining, initial - 1)
    }

    @MainActor
    func testSubscriptionState_consumeFreeAnalysis_whenZero_returnsFalse() {
        let state = SubscriptionState(subscriptionService: makeService())
        state.freeAnalysesRemaining = 0
        let consumed = state.consumeFreeAnalysis()
        XCTAssertFalse(consumed)
        XCTAssertEqual(state.freeAnalysesRemaining, 0)
        XCTAssertEqual(state.analysesUsed, 3)
    }

    @MainActor
    func testSubscriptionState_consumeFreeAnalysis_whenSubscribed_returnsTrueWithoutDecrement() {
        let state = SubscriptionState(subscriptionService: makeService())
        state.currentTier = .premium
        state.freeAnalysesRemaining = 0
        let consumed = state.consumeFreeAnalysis()
        XCTAssertTrue(consumed)
    }

    @MainActor
    func testSubscriptionState_hasEntitlement_premiumUser_returnsTrue() {
        let state = SubscriptionState(subscriptionService: makeService())
        state.currentTier = .premium
        for entitlement in Entitlement.allCases {
            XCTAssertTrue(state.hasEntitlement(entitlement), "Premium should have \(entitlement.rawValue)")
        }
    }

    @MainActor
    func testSubscriptionState_hasEntitlement_freeUser_returnsFalse() {
        let state = SubscriptionState(subscriptionService: makeService())
        state.currentTier = .free
        for entitlement in Entitlement.allCases {
            XCTAssertFalse(state.hasEntitlement(entitlement), "Free should not have \(entitlement.rawValue)")
        }
    }

    @MainActor
    func testSubscriptionState_needsPaywall_forPremiumAnalysis_whenFreeHasQuota_returnsFalse() {
        let state = SubscriptionState(subscriptionService: makeService())
        state.freeAnalysesRemaining = 2
        XCTAssertFalse(state.needsPaywall(for: .premiumAnalysis))
    }

    @MainActor
    func testSubscriptionState_needsPaywall_forPremiumAnalysis_whenQuotaExhausted_returnsTrue() {
        let state = SubscriptionState(subscriptionService: makeService())
        state.freeAnalysesRemaining = 0
        state.currentTier = .free
        XCTAssertTrue(state.needsPaywall(for: .premiumAnalysis))
    }

    @MainActor
    func testSubscriptionState_needsPaywall_forUnlimitedHistory_alwaysTrueForFree() {
        let state = SubscriptionState(subscriptionService: makeService())
        state.freeAnalysesRemaining = 3
        XCTAssertTrue(state.needsPaywall(for: .unlimitedHistory))
    }

    @MainActor
    func testSubscriptionState_needsPaywall_forPremiumUser_alwaysFalse() {
        let state = SubscriptionState(subscriptionService: makeService())
        state.currentTier = .premium
        for entitlement in Entitlement.allCases {
            XCTAssertFalse(state.needsPaywall(for: entitlement))
        }
    }

    func testEntitlement_allCases_count() {
        XCTAssertEqual(Entitlement.allCases.count, 3)
    }

    func testEntitlement_displayNames_areUnique() {
        let names = Set(Entitlement.allCases.map(\.displayName))
        XCTAssertEqual(names.count, Entitlement.allCases.count)
    }

    func testSubscriptionOffering_formattedPrice() {
        let offering = SubscriptionOffering(
            id: "test",
            displayName: "Test",
            description: "Desc",
            price: 4.99,
            currencyCode: "USD",
            period: .monthly,
            entitlements: [.premiumAnalysis]
        )
        XCTAssertTrue(offering.formattedPrice.contains("4.99") || offering.formattedPrice.contains("$4.99"))
    }

    func testSubscriptionOffering_periodText() {
        let monthly = SubscriptionOffering(
            id: "m", displayName: "M", description: "D", price: 1, currencyCode: "USD", period: .monthly, entitlements: []
        )
        XCTAssertEqual(monthly.periodText, "/month")

        let yearly = SubscriptionOffering(
            id: "y", displayName: "Y", description: "D", price: 1, currencyCode: "USD", period: .yearly, entitlements: []
        )
        XCTAssertEqual(yearly.periodText, "/year")
    }

    func testSubscriptionError_errorDescriptions_areNotEmpty() {
        let errors: [SubscriptionError] = [.purchaseFailed, .restoreFailed, .productNotFound, .notAvailable]
        for error in errors {
            XCTAssertFalse(error.errorDescription?.isEmpty ?? true, "Error should have description")
        }
    }
}
