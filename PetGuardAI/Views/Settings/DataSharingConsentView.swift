import SwiftUI

struct DataSharingConsentView: View {
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        Form {
            Section {
                Toggle(isOn: Binding(
                    get: { viewModel.consentRecord.isActive },
                    set: { newValue in
                        if newValue {
                            viewModel.grantMediaConsent()
                        } else {
                            viewModel.revokeMediaConsent()
                        }
                    }
                )) {
                    Text("Allow Media Sharing for Analysis")
                }
            } header: {
                Text("Consent")
            } footer: {
                Text("When enabled, photos and videos you upload during analysis are securely transmitted to our AI service for processing. Media is not stored after the analysis completes.")
            }

            if viewModel.consentRecord.consentedAt != nil {
                Section {
                    LabeledContent("Consented on") {
                        Text(viewModel.consentRecord.consentedAt ?? Date(), style: .date)
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("History")
                }
            }

            if viewModel.consentRecord.revokedAt != nil {
                Section {
                    LabeledContent("Revoked on") {
                        Text(viewModel.consentRecord.revokedAt ?? Date(), style: .date)
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("History")
                }
            }
        }
        .navigationTitle("Data Sharing Consent")
        .navigationBarTitleDisplayMode(.inline)
    }
}
