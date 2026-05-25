import SwiftUI

struct HomeView: View {
    @EnvironmentObject var subscriptionState: SubscriptionState
    @StateObject private var viewModel = HomeViewModel()
    @State private var navigateToAnalyze = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    headerSection
                    if !subscriptionState.isSubscribed {
                        upgradeBanner
                    }
                    petsSection
                    quickAnalyzeSection
                    recentActivitySection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("PetGuard AI")
            .navigationDestination(isPresented: $navigateToAnalyze) {
                AnalyzeView()
            }
        }
    }

    private var upgradeBanner: some View {
        UpgradeCTA(
            subscriptionState: subscriptionState,
            headline: "Unlock Premium Features",
            subtitle: "\(subscriptionState.freeAnalysesRemaining) free analyses left. Upgrade for unlimited access.",
            style: .banner
        )
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Welcome back")
                .font(.title2)
                .fontWeight(.semibold)
            Text("How can I help your pet today?")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }

    private var petsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Your Pets", actionTitle: "View All") {}

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    if viewModel.hasPets {
                        ForEach(viewModel.pets) { pet in
                            PetSummaryCard(pet: pet)
                        }
                    }
                    AddPetCard()
                }
            }
        }
    }

    private var quickAnalyzeSection: some View {
        Button(action: { navigateToAnalyze = true }) {
            HStack(spacing: 12) {
                Image(systemName: "stethoscope")
                    .font(.title2)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Start New Analysis")
                        .font(.headline)
                    Text("Upload a photo and answer symptom questions")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var recentActivitySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Recent Activity", actionTitle: nil) {}

            if viewModel.recentTriageResults.isEmpty {
                Text("No recent analyses. Tap \"Start New Analysis\" to begin.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.vertical, 8)
            } else {
                ForEach(viewModel.recentTriageResults.prefix(3)) { result in
                    TriageResultRow(result: result)
                }
            }
        }
    }
}

private struct PetSummaryCard: View {
    let pet: Pet

    var body: some View {
        VStack(spacing: 8) {
            Group {
                if let data = pet.photoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: pet.species == .dog ? "dog" : "cat")
                        .font(.title)
                        .foregroundColor(.secondary)
                }
            }
            .frame(width: 60, height: 60)
            .clipShape(Circle())
            .background(
                Circle()
                    .fill(Color(.systemGray5))
            )

            Text(pet.name)
                .font(.caption)
                .fontWeight(.medium)
        }
        .frame(width: 90)
        .padding(.vertical, 8)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct AddPetCard: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "plus.circle.fill")
                .font(.title)
                .foregroundColor(.accentColor)
            Text("Add Pet")
                .font(.caption)
                .foregroundColor(.accentColor)
        }
        .frame(width: 90, height: 104)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct TriageResultRow: View {
    let result: TriageResult

    var body: some View {
        HStack(spacing: 12) {
            RiskLevelBadge(level: result.riskLevel, iconOnly: true)
                .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text("Triage Result")
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(result.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct SectionHeader: View {
    let title: String
    let actionTitle: String?
    let action: () -> Void

    var body: some View {
        HStack {
            Text(title)
                .font(.headline)
            Spacer()
            if let actionTitle {
                Button(actionTitle, action: action)
                    .font(.subheadline)
            }
        }
    }
}
