import Foundation

enum Entitlement: String, CaseIterable, Sendable {
    case premiumAnalysis = "premium_analysis"
    case unlimitedHistory = "unlimited_history"
    case advancedTrainingPlans = "advanced_training_plans"

    var displayName: String {
        switch self {
        case .premiumAnalysis: return "Premium Analysis"
        case .unlimitedHistory: return "Unlimited History"
        case .advancedTrainingPlans: return "Advanced Training Plans"
        }
    }

    var description: String {
        switch self {
        case .premiumAnalysis:
            return "AI-powered triage with video analysis, per-category risk breakdown, and detailed next actions"
        case .unlimitedHistory:
            return "Full access to your pet's complete analysis history and trend tracking"
        case .advancedTrainingPlans:
            return "Personalized behavior and recovery training plans based on analysis results"
        }
    }

    var iconName: String {
        switch self {
        case .premiumAnalysis: return "stethoscope.circle"
        case .unlimitedHistory: return "clock.arrow.circlepath"
        case .advancedTrainingPlans: return "figure.run.circle"
        }
    }
}

enum SubscriptionTier: Equatable, Sendable {
    case free
    case premium
    case lifetime
}

@MainActor
final class SubscriptionState: ObservableObject {
    @Published var currentTier: SubscriptionTier = .free
    @Published var freeAnalysesRemaining: Int = 3
    @Published var freeAnalysesTotal: Int = 3
    @Published var offerings: [SubscriptionOffering] = []
    @Published var isLoading: Bool = false
    @Published var isPurchasing: Bool = false
    @Published var purchaseError: String?
    @Published var showPaywall: Bool = false

    private let subscriptionService: SubscriptionServiceProtocol

    var isSubscribed: Bool { currentTier != .free }

    var hasUnlimitedAnalyses: Bool { isSubscribed || freeAnalysesRemaining > 0 }

    var analysesUsed: Int { freeAnalysesTotal - freeAnalysesRemaining }

    init(subscriptionService: SubscriptionServiceProtocol) {
        self.subscriptionService = subscriptionService
    }

    func hasEntitlement(_ entitlement: Entitlement) -> Bool {
        Task {
            await subscriptionService.hasEntitlement(entitlement)
        }
        return currentTier == .premium || currentTier == .lifetime
    }

    func consumeFreeAnalysis() -> Bool {
        if isSubscribed { return true }
        guard freeAnalysesRemaining > 0 else { return false }
        freeAnalysesRemaining -= 1
        return true
    }

    func needsPaywall(for entitlement: Entitlement) -> Bool {
        if isSubscribed { return false }
        switch entitlement {
        case .premiumAnalysis:
            return freeAnalysesRemaining <= 0
        case .unlimitedHistory, .advancedTrainingPlans:
            return true
        }
    }

    func loadOfferings() async {
        isLoading = true
        do {
            offerings = try await subscriptionService.fetchOfferings()
        } catch {
            purchaseError = error.localizedDescription
        }
        isLoading = false
    }

    func purchase(_ offering: SubscriptionOffering) async -> Bool {
        isPurchasing = true
        purchaseError = nil
        do {
            let success = try await subscriptionService.purchase(offering)
            if success {
                currentTier = .premium
                freeAnalysesRemaining = 0
            }
            isPurchasing = false
            return success
        } catch {
            purchaseError = error.localizedDescription
            isPurchasing = false
            return false
        }
    }

    func restorePurchases() async -> Bool {
        isLoading = true
        purchaseError = nil
        do {
            let success = try await subscriptionService.restorePurchases()
            if success {
                currentTier = .premium
            }
            isLoading = false
            return success
        } catch {
            purchaseError = error.localizedDescription
            isLoading = false
            return false
        }
    }
}
