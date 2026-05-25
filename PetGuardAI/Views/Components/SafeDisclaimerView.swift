import SwiftUI

struct SafeDisclaimerView: View {
    let text: String
    let isEmergency: Bool
    let overriddenBySafetyRule: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(isEmergency ? .red : .secondary)
                    .font(.subheadline)

                Text(text)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if overriddenBySafetyRule {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundColor(.green)
                        .font(.subheadline)

                    Text("Safety system override active — emergency rules took precedence over the automated analysis.")
                        .font(.caption2)
                        .foregroundColor(.green)
                }
                .padding(8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.green.opacity(0.08))
                )
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(isEmergency ? Color.red.opacity(0.06) : Color(.tertiarySystemGroupedBackground))
        )
    }
}

struct SafetyBanner: View {
    let state: UserFacingState

    private var backgroundColor: Color {
        switch state {
        case .emergency: return .red
        case .vetSoon: return .orange
        case .monitor: return .yellow
        case .trainingRoutine: return .blue
        }
    }

    private var iconName: String {
        switch state {
        case .emergency: return "cross.case.fill"
        case .vetSoon: return "stethoscope"
        case .monitor: return "eye.fill"
        case .trainingRoutine: return "figure.run"
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: iconName)
                .font(.system(size: 36))
                .foregroundColor(backgroundColor)

            Text(state.headingText)
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

struct SafeCallVetNowButton: View {
    let onCall: () -> Void

    var body: some View {
        Button(action: onCall) {
            HStack(spacing: 10) {
                Image(systemName: "phone.fill")
                Text("Call Vet Now")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.red)
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

struct SafeFindClinicsButton: View {
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                Image(systemName: "mappin.and.ellipse")
                Text("Find Nearby Clinics")
            }
            .font(.subheadline)
            .fontWeight(.medium)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        .buttonStyle(.bordered)
    }
}

struct SafetyObservationsList: View {
    let observations: [SafetyObservation]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("What we noticed", systemImage: "eye")
                .font(.headline)

            ForEach(observations) { observation in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: observation.source == .reported ? "person.text.rectangle" : "camera.viewfinder")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                        .frame(width: 20)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(observation.text)
                            .font(.subheadline)
                        Text(observation.source.label)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color(.systemGray5)))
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
}

struct SafetyActionsList: View {
    let actions: [SafetyAction]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("What to do next", systemImage: "checklist")
                .font(.headline)

            ForEach(actions) { action in
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        if action.isUrgent {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                        } else {
                            Text("\(action.priority)")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.accentColor)
                        }
                    }
                    .frame(width: 24, height: 24)
                    .background(
                        Circle()
                            .fill(action.isUrgent ? Color.red.opacity(0.12) : Color.accentColor.opacity(0.15))
                    )

                    Text(action.text)
                        .font(.subheadline)
                        .fontWeight(action.isUrgent ? .semibold : .regular)
                        .padding(.top, 2)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(action.isUrgent ? Color.red.opacity(0.06) : Color(.tertiarySystemGroupedBackground))
                )
            }
        }
    }
}

struct SafetyUncertaintyList: View {
    let items: [SafetyUncertainty]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Things to keep in mind", systemImage: "lightbulb")
                .font(.headline)

            ForEach(items) { item in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: item.category.iconName)
                        .foregroundColor(.yellow)
                        .font(.subheadline)

                    Text(item.text)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.yellow.opacity(0.06))
                )
            }
        }
    }
}
