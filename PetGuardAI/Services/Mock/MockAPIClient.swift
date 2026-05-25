import Foundation

actor MockAPIClient: APIClientProtocol {
    private let simulatedDelay: UInt64 = 1_000_000_000
    private var authToken: String?

    func request<T: Decodable>(_ endpoint: String, method: HTTPMethod, body: Encodable?) async throws -> T {
        try await Task.sleep(nanoseconds: simulatedDelay)
        throw APIError.serverError(statusCode: 501)
    }

    func upload<T: Decodable>(_ endpoint: String, data: Data, mimeType: String, parameters: [String: String]?) async throws -> T {
        try await Task.sleep(nanoseconds: simulatedDelay)
        throw APIError.serverError(statusCode: 501)
    }

    func setAuthToken(_ token: String) async {
        authToken = token
    }

    func clearAuthToken() async {
        authToken = nil
    }
}
