import SwiftUI

struct PaywallView: View {
    @ObservedObject var subscriptionState: SubscriptionState
    @Environment(\.dismiss) private var dismiss
    @State private var selectedOfferingId: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    featuresSection
                    plansSection
                    purchaseSection
                    restoreSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("PetGuard Premium")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .onAppear {
                Task { await subscriptionState.loadOfferings() }
                if selectedOfferingId == nil {
                    selectedOfferingId = subscriptionState.offerings.last?.id
                }
            }
        }
    }

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "crown.fill")
                .font(.system(size: 44))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.yellow, .orange],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            Text("Unlock the Full Experience")
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)

            Text("Get unlimited AI analyses, complete history, and personalized training plans for your pets.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What's included")
                .font(.headline)

            ForEach(Entitlement.allCases, id: \.self) { entitlement in
                HStack(spacing: 12) {
                    Image(systemName: entitlement.iconName)
                        .font(.title3)
                        .foregroundColor(.accentColor)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(entitlement.displayName)
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Text(entitlement.description)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
            }
        }
    }

    private var plansSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if subscriptionState.isLoading {
                HStack {
                    Spacer()
                    ProgressView("Loading plans...")
                    Spacer()
                }
            } else {
                ForEach(subscriptionState.offerings) { offering in
                    PlanCard(
                        offering: offering,
                        isSelected: selectedOfferingId == offering.id,
                        onSelect: {
                            selectedOfferingId = offering.id
                        }
                    )
                }
            }
        }
    }

    private var purchaseSection: some View {
        VStack(spacing: 8) {
            if let error = subscriptionState.purchaseError {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
            }

            Button {
                guard let selectedId = selectedOfferingId,
                      let offering = subscriptionState.offerings.first(where: { $0.id == selectedId })
                else { return }

                Task {
                    let success = await subscriptionState.purchase(offering)
                    if success { dismiss() }
                }
            } label: {
                HStack {
                    if subscriptionState.isPurchasing {
                        ProgressView()
                            .tint(.white)
                    }
                    Text(subscriptionState.isPurchasing ? "Purchasing..." : "Subscribe")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(subscriptionState.isPurchasing ? Color.gray : Color.accentColor)
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(subscriptionState.isPurchasing || selectedOfferingId == nil)

            Text("Auto-renewing. Cancel anytime in Settings.")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }

    private var restoreSection: some View {
        Button {
            Task { await subscriptionState.restorePurchases() }
        } label: {
            Text("Restore Purchases")
                .font(.subheadline)
                .foregroundColor(.accentColor)
        }
        .disabled(subscriptionState.isLoading)
    }
}

private struct PlanCard: View {
    let offering: SubscriptionOffering
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(offering.displayName)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text(offering.description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(offering.formattedPrice)
                        .font(.headline)
                    Text(offering.periodText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}
