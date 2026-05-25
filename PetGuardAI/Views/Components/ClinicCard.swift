import SwiftUI

struct ClinicCard: View {
    let clinic: VeterinaryClinic
    let onCall: () -> Void
    let onDirections: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(clinic.name)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text(clinic.address)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.yellow)
                    Text(String(format: "%.1f", clinic.rating))
                        .font(.caption)
                        .fontWeight(.medium)
                }
            }

            HStack(spacing: 8) {
                Text(String(format: "%.1f km away", clinic.distanceInKm))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 12) {
                Button(action: onCall) {
                    Label("Call", systemImage: "phone.fill")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .buttonStyle(.bordered)

                Button(action: onDirections) {
                    Label("Directions", systemImage: "map.fill")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
