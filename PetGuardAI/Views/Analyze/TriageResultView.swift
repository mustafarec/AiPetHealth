import SwiftUI

struct TriageResultView: View {
    @ObservedObject var viewModel: AnalyzeViewModel
    let result: TriageResult

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                riskBanner

                if result.isEmergencyCase {
                    EmergencyCTA()
                }

                if !result.signals.isEmpty {
                    signalsSection
                }

                if result.hasCategoryBreakdown {
                    categoryBreakdownSection
                }

                uncertaintySection

                actionItemsSection

                if result.hasTips {
                    tipsSection
                }

                if let meta = result.metadata {
                    metadataSection(meta)
                }

                buttonsSection
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Triage Result")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var riskBanner: some View {
        VStack(spacing: 12) {
            RiskLevelBadge(level: result.riskLevel, iconOnly: false)

            if result.needsHumanVetReview {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                    Text("Veterinary review recommended")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .foregroundColor(.orange)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.orange.opacity(0.12)))
            }

            Text(result.createdAt.formatted(date: .abbreviated, time: .shortened))
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    private var signalsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Visible Signals", systemImage: "eye")
                .font(.headline)

            ForEach(result.signals) { signal in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: signal.source == .questionnaire ? "person.text.rectangle" : "camera.viewfinder")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                        .frame(width: 20)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(signal.signal)
                            .font(.subheadline)
                        HStack(spacing: 8) {
                            Text(signal.source == .questionnaire ? "Reported" : "AI detected")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule()
                                        .fill(Color(.systemGray5))
                                )
                            if let confidence = signal.confidenceText {
                                Text(confidence)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.tertiarySystemGroupedBackground))
                )
            }
        }
    }

    private var categoryBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Category Breakdown", systemImage: "list.bullet.clipboard")
                .font(.headline)

            ForEach(result.questionBasedRisks) { risk in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(risk.category.capitalized)
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Spacer()
                        RiskLevelBadge(level: risk.riskLevel, iconOnly: true)
                    }
                    Text(risk.explanation)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.tertiarySystemGroupedBackground))
                )
            }
        }
    }

    private var uncertaintySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Important Notes", systemImage: "exclamationmark.shield")
                .font(.headline)

            ForEach(result.uncertaintyNotes) { note in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: note.isOverall ? "info.circle.fill" : "questionmark.circle")
                        .foregroundColor(.yellow)
                        .font(.subheadline)

                    VStack(alignment: .leading, spacing: 4) {
                        if !note.isOverall {
                            Text(note.category.replacingOccurrences(of: "_", with: " ").capitalized)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                        }
                        Text(note.note)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.yellow.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.yellow.opacity(0.2), lineWidth: 1)
                )
            }
        }
    }

    private var actionItemsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Recommended Next Actions", systemImage: "checklist")
                .font(.headline)

            ForEach(result.actionItems.sorted(by: { $0.priority < $1.priority })) { item in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(item.priority)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.accentColor)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.accentColor.opacity(0.15)))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.action)
                            .font(.subheadline)
                        Text(item.urgency.displayText)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule()
                                    .fill(urgencyColor(item.urgency).opacity(0.12))
                            )
                    }
                    .padding(.top, 2)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(.tertiarySystemGroupedBackground))
                )
            }
        }
    }

    private func tipsSection() -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Training Tips", systemImage: "lightbulb")
                .font(.headline)

            ForEach(result.tips) { tip in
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
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.blue.opacity(0.15), lineWidth: 1)
                )
            }
        }
    }

    private func metadataSection(_ meta: AnalysisMetadata) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Analysis Info", systemImage: "gearshape.2")
                .font(.caption)
                .foregroundColor(.secondary)

            HStack(spacing: 16) {
                LabeledContent("Model", value: "\(meta.modelName) v\(meta.modelVersion)")
                LabeledContent("Time", value: meta.processingTimeFormatted)
                if meta.mediaAnalyzed {
                    Label("Media analyzed", systemImage: "checkmark")
                        .font(.caption2)
                        .foregroundColor(.green)
                }
            }
            .font(.caption2)
            .foregroundColor(.secondary)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(.tertiarySystemGroupedBackground))
        )
    }

    private var buttonsSection: some View {
        VStack(spacing: 8) {
            Button {
                viewModel.resetFlow()
            } label: {
                Label("Start New Analysis", systemImage: "arrow.counterclockwise")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.borderedProminent)

            Text(Constants.disclaimer)
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 8)
        }
        .padding(.top, 8)
    }

    private func urgencyColor(_ urgency: UrgencyLevel) -> Color {
        switch urgency {
        case .immediate: return .red
        case .within2h: return .orange
        case .within24h: return .yellow
        case .within48h: return .blue
        case .ongoing: return .gray
        }
    }
}
