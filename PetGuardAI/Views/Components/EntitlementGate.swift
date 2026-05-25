import SwiftUI

struct EntitlementGate<Content: View, LockedContent: View>: View {
    let entitlement: Entitlement
    @ObservedObject var subscriptionState: SubscriptionState
    let content: () -> Content
    let lockedContent: (() -> LockedContent)?

    init(
        entitlement: Entitlement,
        subscriptionState: SubscriptionState,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder locked: @escaping () -> LockedContent
    ) {
        self.entitlement = entitlement
        self.subscriptionState = subscriptionState
        self.content = content
        self.lockedContent = locked
    }

    init(
        entitlement: Entitlement,
        subscriptionState: SubscriptionState,
        @ViewBuilder content: @escaping () -> Content
    ) where LockedContent == EmptyView {
        self.entitlement = entitlement
        self.subscriptionState = subscriptionState
        self.content = content
        self.lockedContent = nil
    }

    var body: some View {
        if subscriptionState.hasEntitlement(entitlement) {
            content()
        } else {
            if let lockedContent {
                lockedContent()
            } else {
                content()
                    .disabled(true)
                    .blur(radius: 3)
            }
        }
    }
}

struct FeatureGatedButton<Label: View>: View {
    let entitlement: Entitlement
    @ObservedObject var subscriptionState: SubscriptionState
    let label: () -> Label
    let action: () -> Void

    init(
        entitlement: Entitlement,
        subscriptionState: SubscriptionState,
        action: @escaping () -> Void,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self.entitlement = entitlement
        self.subscriptionState = subscriptionState
        self.action = action
        self.label = label
    }

    var body: some View {
        Button {
            if subscriptionState.hasEntitlement(entitlement) {
                action()
            } else {
                subscriptionState.showPaywall = true
            }
        } label: {
            HStack {
                label()
                if !subscriptionState.hasEntitlement(entitlement) {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

func checkEntitlement(
    _ entitlement: Entitlement,
    state: SubscriptionState,
    onGranted: @escaping () -> Void
) {
    if state.hasEntitlement(entitlement) {
        onGranted()
    } else {
        state.showPaywall = true
    }
}
