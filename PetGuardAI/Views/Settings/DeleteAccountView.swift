import SwiftUI

struct DeleteAccountView: View {
    @StateObject private var viewModel = SettingsViewModel()
    @State private var isConfirming = false
    @State private var resultMessage: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.red)

            Text("Delete Account")
                .font(.title2)
                .fontWeight(.bold)

            Text("""
                This action is permanent and cannot be undone.

                All your data will be permanently deleted, including:
                - Your profile
                - All pet profiles
                - All journal entries and triage history
                - All media you have uploaded
                - Your subscription

                This will take effect immediately.
                """)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Spacer()

            VStack(spacing: 12) {
                Button(role: .destructive) {
                    isConfirming = true
                } label: {
                    HStack {
                        if viewModel.isDeleting {
                            ProgressView()
                                .tint(.white)
                        }
                        Text("Delete My Account")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(viewModel.isDeleting)
                .confirmationDialog("Are you sure?", isPresented: $isConfirming, titleVisibility: .visible) {
                    Button("Delete Account", role: .destructive) {
                        Task {
                            let success = await viewModel.deleteAccount()
                            if success {
                                dismiss()
                            } else {
                                resultMessage = "Failed to delete account."
                            }
                        }
                    }
                    Button("Cancel", role: .cancel) {}
                }

                Button {
                    dismiss()
                } label: {
                    Text("Cancel")
                        .font(.headline)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
        .navigationTitle("Delete Account")
        .navigationBarTitleDisplayMode(.inline)
    }
}
