import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var accentColor: Color = .blue
    @Published var consentRecord: ConsentRecord = ConsentRecord()

    let subscriptionState: SubscriptionState

    #if DEBUG
    let isMockMode: Bool = true
    #else
    let isMockMode: Bool = false
    #endif

    init() {
        let subscriptionService: SubscriptionServiceProtocol = MockSubscriptionService(
            isSubscribed: false,
            freeAnalyses: 3
        )
        self.subscriptionState = SubscriptionState(subscriptionService: subscriptionService)
    }
}
