import SwiftUI

struct ConsentPromptView: View {
    @ObservedObject var viewModel: AnalyzeViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: "hand.raised.slash")
                    .font(.system(size: 48))
                    .foregroundColor(.orange)

                Text("Media Sharing Consent")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("To analyze your pet's photo or video, we need to send it to our secure AI service. Your media is only used for this analysis and is not stored permanently.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                VStack(alignment: .leading, spacing: 12) {
                    Label("Media is encrypted in transit", systemImage: "lock.shield")
                    Label("Media is deleted after analysis completes", systemImage: "trash.slash")
                    Label("You can revoke consent at any time in Settings", systemImage: "gearshape")
                }
                .font(.subheadline)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(.secondarySystemGroupedBackground))
                )

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        viewModel.grantConsent()
                        dismiss()
                    } label: {
                        Text("I Consent — Continue")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.accentColor)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button {
                        dismiss()
                    } label: {
                        Text("Not Now")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.accentColor)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .navigationTitle("Consent Required")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
