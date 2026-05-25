import Foundation

final class FailingAPIClient: APIClientProtocol, @unchecked Sendable {
    enum FailureMode: Sendable {
        case throwsError(Error)
        case returnsStatusCode(Int, Data?)
        case networkFailure
        case malformedJSON
        case emptyBody
    }

    private let mode: FailureMode
    private var authToken: String?

    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    init(mode: FailureMode) {
        self.mode = mode
    }

    func setAuthToken(_ token: String) async {
        authToken = token
    }

    func clearAuthToken() async {
        authToken = nil
    }

    func request<T: Decodable>(_ endpoint: String, method: HTTPMethod, body: Encodable?) async throws -> T {
        switch mode {
        case .throwsError(let error):
            throw error

        case .returnsStatusCode(let code, let bodyData):
            throw errorForStatusCode(code, body: bodyData)

        case .networkFailure:
            throw APIError.networkError(underlying: URLError(.notConnectedToInternet))

        case .malformedJSON:
            let badData = Data("{invalid json".utf8)
            do {
                return try decoder.decode(T.self, from: badData)
            } catch let error as DecodingError {
                throw APIError.decodingError(underlying: error)
            } catch {
                throw error
            }

        case .emptyBody:
            if T.self == EmptyResponse.self {
                return EmptyResponse() as! T
            }
            throw APIError.decodingError(underlying: DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: [], debugDescription: "Empty response body")
            ))
        }
    }

    func upload<T: Decodable>(_ endpoint: String, data: Data, mimeType: String, parameters: [String: String]?) async throws -> T {
        switch mode {
        case .throwsError(let error):
            throw error

        case .returnsStatusCode(let code, let bodyData):
            throw errorForStatusCode(code, body: bodyData)

        case .networkFailure:
            throw APIError.networkError(underlying: URLError(.notConnectedToInternet))

        case .malformedJSON:
            let badData = Data("{bad".utf8)
            do {
                return try decoder.decode(T.self, from: badData)
            } catch {
                throw APIError.decodingError(underlying: error)
            }

        case .emptyBody:
            if T.self == EmptyResponse.self {
                return EmptyResponse() as! T
            }
            throw APIError.decodingError(underlying: DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: [], debugDescription: "Empty response body")
            ))
        }
    }

    private func errorForStatusCode(_ code: Int, body: Data?) -> APIError {
        if let body = body, let errorResponse = try? decoder.decode(APIErrorResponse.self, from: body),
           let mapped = APIError(from: errorResponse) {
            return mapped
        }
        switch code {
        case 401: return .unauthorized
        case 403: return .forbidden
        case 404: return .notFound
        case 408: return .analysisTimeout
        case 413: return .uploadTooLarge
        case 415: return .unsupportedMediaType
        case 422:
            if let body = body,
               let errorResponse = try? decoder.decode(APIErrorResponse.self, from: body) {
                if errorResponse.error.code == "ANALYSIS_FAILED" {
                    return .analysisFailed(message: errorResponse.error.message)
                }
                return .validationError(message: errorResponse.error.message)
            }
            return .validationError(message: "Validation failed")
        case 429: return .rateLimited(retryAfter: nil)
        case 500: return .serverError(statusCode: 500)
        case 503: return .serviceUnavailable
        default: return .serverError(statusCode: code)
        }
    }
}

struct EmptyResponse: Decodable, Sendable {}
