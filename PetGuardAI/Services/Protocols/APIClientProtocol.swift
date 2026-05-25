import Foundation

protocol APIClientProtocol: Sendable {
    func request<T: Decodable>(_ endpoint: String, method: HTTPMethod, body: Encodable?) async throws -> T
    func upload<T: Decodable>(_ endpoint: String, data: Data, mimeType: String, parameters: [String: String]?) async throws -> T
    func setAuthToken(_ token: String) async
    func clearAuthToken() async
}

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}

enum APIError: LocalizedError {
    case unauthorized
    case forbidden
    case notFound
    case serverError(statusCode: Int)
    case networkError(underlying: Error)
    case decodingError(underlying: Error)
    case invalidURL
    case consentRequired
    case rateLimited(retryAfter: TimeInterval?)
    case analysisFailed(message: String)
    case analysisTimeout
    case uploadTooLarge
    case unsupportedMediaType
    case validationError(message: String)
    case serviceUnavailable

    init?(from errorResponse: APIErrorResponse) {
        switch APIErrorCode(rawValue: errorResponse.error.code) {
        case .unauthorized: self = .unauthorized
        case .forbidden: self = .forbidden
        case .consentRequired: self = .consentRequired
        case .notFound: self = .notFound
        case .rateLimited: self = .rateLimited(retryAfter: nil)
        case .analysisFailed: self = .analysisFailed(message: errorResponse.error.message)
        case .analysisTimeout: self = .analysisTimeout
        case .uploadTooLarge: self = .uploadTooLarge
        case .unsupportedMediaType: self = .unsupportedMediaType
        case .validationError: self = .validationError(message: errorResponse.error.message)
        case .serviceUnavailable: self = .serviceUnavailable
        case .internalError: self = .serverError(statusCode: 500)
        case nil: return nil
        }
    }

    var errorDescription: String? {
        switch self {
        case .unauthorized: return "Session expired. Please sign in again."
        case .forbidden: return "You don't have permission to access this resource."
        case .notFound: return "The requested resource was not found."
        case .serverError(let code): return "Server error (code \(code)). Please try again."
        case .networkError(let error): return "Network error: \(error.localizedDescription)"
        case .decodingError: return "Unable to process the server response."
        case .invalidURL: return "Invalid request URL."
        case .consentRequired: return "Media sharing consent is required. Enable it in Settings."
        case .rateLimited: return "Too many requests. Please wait a moment."
        case .analysisFailed(let msg): return "Analysis failed: \(msg)"
        case .analysisTimeout: return "Analysis timed out. Please try again."
        case .uploadTooLarge: return "File is too large. Maximum size is 20 MB."
        case .unsupportedMediaType: return "This file type is not supported."
        case .validationError(let msg): return "Invalid request: \(msg)"
        case .serviceUnavailable: return "Service is temporarily unavailable. Please try again later."
        }
    }
}
