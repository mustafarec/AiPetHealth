import Foundation

struct APIErrorResponse: Decodable, Sendable {
    let error: APIErrorDetail
}

struct APIErrorDetail: Decodable, Sendable {
    let code: String
    let message: String
    let details: [APIErrorField]?
    let requestId: String

    enum CodingKeys: String, CodingKey {
        case code, message, details
        case requestId = "request_id"
    }
}

struct APIErrorField: Decodable, Sendable {
    let field: String?
    let reason: String?
}

enum APIErrorCode: String, Sendable {
    case unauthorized = "UNAUTHORIZED"
    case forbidden = "FORBIDDEN"
    case notFound = "NOT_FOUND"
    case validationError = "VALIDATION_ERROR"
    case consentRequired = "CONSENT_REQUIRED"
    case rateLimited = "RATE_LIMITED"
    case analysisFailed = "ANALYSIS_FAILED"
    case analysisTimeout = "ANALYSIS_TIMEOUT"
    case uploadTooLarge = "UPLOAD_TOO_LARGE"
    case unsupportedMediaType = "UNSUPPORTED_MEDIA_TYPE"
    case internalError = "INTERNAL_ERROR"
    case serviceUnavailable = "SERVICE_UNAVAILABLE"
}
