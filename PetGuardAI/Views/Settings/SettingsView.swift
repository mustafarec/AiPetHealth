import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel = SettingsViewModel()
    @State private var showPrivacyPolicy = false
    @State private var showDeleteConfirmation = false
    @State private var deleteResultMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                dataSharingSection
                accountSection
                aboutSection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showPrivacyPolicy) {
                PrivacyPolicyView()
            }
            .alert("Delete Account", isPresented: $showDeleteConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    Task {
                        let success = await viewModel.deleteAccount()
                        deleteResultMessage = success
                            ? "Account deleted successfully."
                            : "Failed to delete account. Please try again."
                    }
                }
            } message: {
                Text("This action is permanent. All your data, pets, and journal entries will be permanently removed.")
            }
            .alert("Account", isPresented: Binding(
                get: { deleteResultMessage != nil },
                set: { if !$0 { deleteResultMessage = nil } }
            )) {
                Button("OK") { deleteResultMessage = nil }
            } message: {
                Text(deleteResultMessage ?? "")
            }
        }
    }

    private var dataSharingSection: some View {
        Section {
            NavigationLink {
                DataSharingConsentView(viewModel: viewModel)
            } label: {
                HStack {
                    Label("Data Sharing Consent", systemImage: "hand.raised")
                    Spacer()
                    Text(viewModel.canShareMedia ? "Granted" : "Revoked")
                        .foregroundColor(viewModel.canShareMedia ? .green : .secondary)
                }
            }
        } header: {
            Text("Privacy Controls")
        } footer: {
            Text("Control whether media can be sent to third-party AI services for analysis.")
        }
    }

    private var accountSection: some View {
        Section {
            NavigationLink {
                PrivacyPolicyView()
            } label: {
                Label("Privacy Policy", systemImage: "doc.text")
            }

            Button(role: .destructive) {
                showDeleteConfirmation = true
            } label: {
                Label("Delete Account", systemImage: "person.crop.circle.badge.xmark")
            }
        } header: {
            Text("Account")
        }
    }

    private var aboutSection: some View {
        Section {
            HStack {
                Text("Version")
                Spacer()
                Text("1.0.0")
                    .foregroundColor(.secondary)
            }

            HStack {
                Text("Platform")
                Spacer()
                Text("iOS")
                    .foregroundColor(.secondary)
            }
        } header: {
            Text("About")
        } footer: {
            Text("PetGuard AI provides informational triage. It is not a substitute for professional veterinary care.")
        }
    }
}
