import Foundation

protocol SubscriptionServiceProtocol: Sendable {
    var isSubscribed: Bool { get async }
    var isLifetime: Bool { get async }

    func fetchOfferings() async throws -> [SubscriptionOffering]
    func purchase(_ offering: SubscriptionOffering) async throws -> Bool
    func restorePurchases() async throws -> Bool
    func manageSubscriptionURL() -> URL?
    func hasEntitlement(_ entitlement: Entitlement) async -> Bool
    func freeAnalysesRemaining() async -> Int
    func consumeFreeAnalysis() async -> Bool
}

struct SubscriptionOffering: Identifiable, Equatable, Sendable {
    let id: String
    let displayName: String
    let description: String
    let price: Decimal
    let currencyCode: String
    let period: SubscriptionPeriod
    let entitlements: [Entitlement]

    var formattedPrice: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        return formatter.string(from: price as NSDecimalNumber) ?? "\(currencyCode) \(price)"
    }

    var periodText: String {
        switch period {
        case .monthly: return "/month"
        case .yearly: return "/year"
        case .lifetime: return "one-time"
        }
    }
}

enum SubscriptionPeriod: String, Equatable, Sendable {
    case monthly
    case yearly
    case lifetime
}
