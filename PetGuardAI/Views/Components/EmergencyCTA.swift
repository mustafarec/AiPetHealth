import SwiftUI

struct EmergencyCTA: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "cross.case.fill")
                    .font(.title2)
                    .foregroundColor(.white)
                Text("Emergency Care Recommended")
                    .font(.headline)
                    .foregroundColor(.white)
            }

            Text("Based on the reported symptoms, we strongly recommend seeking immediate veterinary attention. Do not wait — some conditions worsen rapidly.")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.9))

            Button {
                if let url = URL(string: "tel://911") {
                    UIApplication.shared.open(url)
                }
            } label: {
                Label("Call Emergency Vet", systemImage: "phone.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.red)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            // TODO: Replace 911 with location-aware emergency vet number
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.red)
        )
    }
}
