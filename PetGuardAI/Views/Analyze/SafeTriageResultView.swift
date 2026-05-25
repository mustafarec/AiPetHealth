import SwiftUI

struct SafeTriageResultView: View {
    @ObservedObject var viewModel: AnalyzeViewModel
    let safeResult: SafeTriageResult

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                SafetyBanner(state: safeResult.userFacingState)

                if safeResult.userFacingState.shouldShowEmergencyCTA {
                    SafeCallVetNowButton {
                        if let url = URL(string: "tel://911") {
                            UIApplication.shared.open(url)
                        }
                    }
                }

                if safeResult.overriddenBySafetyRule {
                    overrideNotice
                }

                summarySection

                if !safeResult.detailedObservations.isEmpty {
                    SafetyObservationsList(observations: safeResult.detailedObservations)
                }

                if !safeResult.uncertaintyItems.isEmpty {
                    SafetyUncertaintyList(items: safeResult.uncertaintyItems)
                }

                if safeResult.hasMediaQualityIssue {
                    mediaQualitySection
                }

                SafetyActionsList(actions: safeResult.recommendedActions)

                if safeResult.userFacingState.shouldShowNearbyClinicsCTA {
                    SafeFindClinicsButton {
                        // Navigate to Care tab (handled by parent with tab selection or callback)
                    }
                }

                if safeResult.userFacingState.shouldShowTrainingTips && !safeResult.trainingTips.isEmpty {
                    trainingTipsSection
                }

                SafeDisclaimerView(
                    text: safeResult.disclaimerText,
                    isEmergency: safeResult.userFacingState == .emergency,
                    overriddenBySafetyRule: safeResult.overriddenBySafetyRule
                )

                newAnalysisButton
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Result")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var overrideNotice: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Safety Alert", systemImage: "checkmark.shield.fill")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.green)

            Text("Our safety system identified the following:")
                .font(.caption)
                .foregroundColor(.secondary)

            ForEach(safeResult.triggeredRules) { rule in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundColor(.red)
                    Text(rule.displayName)
                        .font(.caption)
                        .fontWeight(.medium)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.green.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.green.opacity(0.2), lineWidth: 1)
        )
    }

    private var summarySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Summary")
                .font(.headline)
            Text(safeResult.safetySummary)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }

    private var mediaQualitySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Media Quality Note", systemImage: "camera.viewfinder")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.orange)

            ForEach(safeResult.mediaQualityNotes, id: \.self) { note in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lightbulb")
                        .font(.caption)
                        .foregroundColor(.orange)
                    Text(note)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.orange.opacity(0.06))
                )
            }
        }
    }

    private var trainingTipsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Training & Routine Tips", systemImage: "figure.run")
                .font(.headline)

            ForEach(safeResult.trainingTips) { tip in
                VStack(alignment: .leading, spacing: 8) {
                    Text(tip.title)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text(tip.description)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    if let caution = tip.caution {
                        Label(caution, systemImage: "exclamationmark.triangle")
                            .font(.caption2)
                            .foregroundColor(.orange)
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.blue.opacity(0.06))
                )
            }
        }
    }

    private var newAnalysisButton: some View {
        Button {
            viewModel.resetFlow()
        } label: {
            Label("Start New Analysis", systemImage: "arrow.counterclockwise")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
        }
        .buttonStyle(.borderedProminent)
        .padding(.top, 8)
    }
}
