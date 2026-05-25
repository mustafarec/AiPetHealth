import SwiftUI

struct UpgradeCTA: View {
    @ObservedObject var subscriptionState: SubscriptionState
    let entitlement: Entitlement?
    let headline: String
    let subtitle: String
    let style: UpgradeCTAStyle

    enum UpgradeCTAStyle {
        case banner
        case card
        case inline
    }

    init(
        subscriptionState: SubscriptionState,
        for entitlement: Entitlement? = nil,
        headline: String,
        subtitle: String,
        style: UpgradeCTAStyle = .banner
    ) {
        self.subscriptionState = subscriptionState
        self.entitlement = entitlement
        self.headline = headline
        self.subtitle = subtitle
        self.style = style
    }

    var body: some View {
        if !subscriptionState.isSubscribed {
            Button {
                subscriptionState.showPaywall = true
            } label: {
                switch style {
                case .banner:
                    bannerContent
                case .card:
                    cardContent
                case .inline:
                    inlineContent
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var bannerContent: some View {
        HStack(spacing: 12) {
            Image(systemName: "crown.fill")
                .foregroundColor(.yellow)
                .font(.title2)

            VStack(alignment: .leading, spacing: 4) {
                Text(headline)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text("Upgrade")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.orange, .yellow],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                )
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.yellow.opacity(0.3), lineWidth: 1)
                )
        )
    }

    private var cardContent: some View {
        VStack(spacing: 12) {
            Image(systemName: "crown.fill")
                .font(.title)
                .foregroundColor(.yellow)

            Text(headline)
                .font(.headline)

            Text(subtitle)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Text("Upgrade to Premium")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.accentColor)
                )
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: .black.opacity(0.05), radius: 8, y: 2)
        )
    }

    private var inlineContent: some View {
        HStack(spacing: 6) {
            Image(systemName: "crown.fill")
                .font(.caption)
                .foregroundColor(.yellow)
            Text(headline)
                .font(.subheadline)
                .foregroundColor(.accentColor)
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct FreeAnalysesCounter: View {
    let remaining: Int
    let total: Int
    let onUpgrade: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ForEach(0..<total, id: \.self) { index in
                    Circle()
                        .fill(index < remaining ? Color.accentColor : Color(.systemGray4))
                        .frame(width: 12, height: 12)
                }
            }

            if remaining > 0 {
                Text("\(remaining) free \(remaining == 1 ? "analysis" : "analyses") remaining")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Button(action: onUpgrade) {
                    HStack(spacing: 4) {
                        Image(systemName: "crown.fill")
                        Text("Upgrade for unlimited analyses")
                    }
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.accentColor)
                }
            }
        }
    }
}
