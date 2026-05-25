import SwiftUI

struct PrivacyPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Privacy Policy")
                    .font(.title)
                    .fontWeight(.bold)

                Text("Last updated: January 2026")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("""
                PetGuard AI ("we," "our," or "us") is committed to protecting your privacy. This Privacy Policy explains how we collect, use, and safeguard your information when you use our application.

                1. Information We Collect
                We may collect the following types of information:
                - Account information (name, email address)
                - Pet profiles (name, species, breed, age, weight)
                - Photos and videos you upload for analysis
                - Symptom answers you provide during triage
                - Device information for app functionality

                2. How We Use Your Information
                - To provide AI-based health and behavior triage for your pets
                - To display nearby veterinary clinics
                - To improve our triage models (in anonymized, aggregated form)
                - To manage your subscription

                3. Data Sharing
                - Media you upload is transmitted to our secure AI analysis service
                - Media is processed in real-time and deleted after the analysis completes
                - We do not sell your personal data
                - We may share anonymized aggregate data for research purposes

                4. Data Retention
                - Pet profiles and journal history are retained until you delete your account
                - Uploaded media is deleted after analysis completes
                - Account data is deleted upon account deletion request

                5. Your Rights
                - You can revoke media sharing consent at any time in Settings
                - You can request account deletion which removes all associated data
                - You can request a copy of your data

                6. Security
                - All data transmission uses encryption (TLS)
                - Media is encrypted at rest during processing
                - We follow industry best practices for data security

                7. Contact
                For privacy-related questions, contact: privacy@petguardai.com

                Disclaimer: PetGuard AI provides informational triage only. It does not provide medical diagnosis, treatment recommendations, or prescription advice. Always consult a licensed veterinarian for health concerns.
                """)
                .font(.subheadline)
                .foregroundColor(.secondary)
            }
            .padding()
        }
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
    }
}
