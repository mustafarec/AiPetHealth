import SwiftUI

struct RiskLevelBadge: View {
    let level: RiskLevel
    var iconOnly: Bool = false

    private var color: Color {
        switch level {
        case .low: return .green
        case .moderate: return .orange
        case .high: return .red
        case .emergency: return .red
        }
    }

    var body: some View {
        if iconOnly {
            Image(systemName: level.systemImageName)
                .foregroundColor(color)
                .font(.title2)
        } else {
            HStack(spacing: 6) {
                Image(systemName: level.systemImageName)
                Text(level.displayName)
                    .fontWeight(.semibold)
            }
            .font(.subheadline)
            .foregroundColor(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(color.opacity(0.12))
            )
            .overlay(
                Capsule()
                    .stroke(color.opacity(0.3), lineWidth: 1)
            )
        }
    }
}
