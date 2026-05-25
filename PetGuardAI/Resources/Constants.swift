import Foundation

enum Constants {
    // TODO: Replace with actual backend URL when available
    static let apiBaseURL: String = "https://api.petguardai.com/v1"

    // TODO: Replace with actual RevenueCat API key when integrated
    static let revenueCatAPIKey: String = "REVENUECAT_API_KEY_PLACEHOLDER"

    static let appName: String = "PetGuard AI"
    static let appVersion: String = "1.0.0"
    static let minimumSupportedIOSVersion: String = "17.0"

    static let defaultClinicSearchRadiusKm: Double = 10.0
    static let triageRequestTimeoutSeconds: Double = 30.0
    static let maxMediaUploadSizeMB: Int = 20

    static let privacyPolicyURL: String = "https://petguardai.com/privacy"
    static let supportEmail: String = "support@petguardai.com"

    static let disclaimer: String = """
    PetGuard AI provides informational triage only. It provides informational guidance, \
    does not prescribe medication, and makes no claims of certainty. \
    Always consult a licensed veterinarian for health concerns.
    """
}
