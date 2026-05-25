import Foundation
import XCTest
@testable import PetGuardAI

final class MockURLProtocol: URLProtocol {
    static var responseHandler: ((URLRequest) throws -> (HTTPURLResponse, Data?))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        guard let handler = Self.responseHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            if let data = data {
                client?.urlProtocol(self, didLoad: data)
            }
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }
}

final class LiveAPIClientDirectTests: XCTestCase {

    override func setUp() {
        MockURLProtocol.responseHandler = nil
    }

    override func tearDown() {
        MockURLProtocol.responseHandler = nil
    }

    func makeClient() -> LiveAPIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: config)
        return LiveAPIClient(baseURL: URL(string: "https://api.petguardai.com")!, session: session)
    }

    func makeResponse(statusCode: Int, body: Data? = nil) -> HTTPURLResponse {
        HTTPURLResponse(
            url: URL(string: "https://api.petguardai.com/v1/test")!,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: nil
        )!
    }

    func testRequest_success_decodesJSON() async throws {
        let client = makeClient()
        let responseBody = """
        {"id":"abc","name":"Buddy","species":"dog","created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}
        """

        MockURLProtocol.responseHandler = { _ in
            (self.makeResponse(statusCode: 200, body: Data(responseBody.utf8)), Data(responseBody.utf8))
        }

        let result: PetResponse = try await client.request("/v1/pets/abc", method: .get, body: nil)
        XCTAssertEqual(result.name, "Buddy")
        XCTAssertEqual(result.species, "dog")
    }

    func testRequest_401_throwsUnauthorized() async {
        let client = makeClient()
        MockURLProtocol.responseHandler = { _ in (self.makeResponse(statusCode: 401), nil) }

        do {
            let _: EmptyResponse = try await client.request("/v1/test", method: .get, body: nil)
            XCTFail("Expected unauthorized")
        } catch let error as APIError {
            XCTAssertEqual(error, .unauthorized)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testRequest_403_throwsForbidden() async {
        let client = makeClient()
        MockURLProtocol.responseHandler = { _ in (self.makeResponse(statusCode: 403), nil) }

        do {
            let _: EmptyResponse = try await client.request("/v1/test", method: .get, body: nil)
            XCTFail("Expected forbidden")
        } catch let error as APIError {
            XCTAssertEqual(error, .forbidden)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testRequest_404_throwsNotFound() async {
        let client = makeClient()
        MockURLProtocol.responseHandler = { _ in (self.makeResponse(statusCode: 404), nil) }

        do {
            let _: EmptyResponse = try await client.request("/v1/test", method: .get, body: nil)
            XCTFail("Expected notFound")
        } catch let error as APIError {
            XCTAssertEqual(error, .notFound)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testRequest_500_mapsErrorFromBody() async {
        let client = makeClient()
        let errorBody = """
        {"error": {"code": "INTERNAL_ERROR", "message": "Something broke", "details": [], "request_id": "req_x"}}
        """
        MockURLProtocol.responseHandler = { _ in
            (self.makeResponse(statusCode: 500, body: Data(errorBody.utf8)), Data(errorBody.utf8))
        }

        do {
            let _: EmptyResponse = try await client.request("/v1/test", method: .get, body: nil)
            XCTFail("Expected serverError")
        } catch let error as APIError {
            if case .serverError(let code) = error {
                XCTAssertEqual(code, 500)
            } else {
                XCTFail("Expected serverError, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testRequest_503_throwsServiceUnavailable() async {
        let client = makeClient()
        let errorBody = """
        {"error": {"code": "SERVICE_UNAVAILABLE", "message": "Down for maintenance", "details": [], "request_id": "req_svc"}}
        """
        MockURLProtocol.responseHandler = { _ in
            (self.makeResponse(statusCode: 503, body: Data(errorBody.utf8)), Data(errorBody.utf8))
        }

        do {
            let _: EmptyResponse = try await client.request("/v1/test", method: .get, body: nil)
            XCTFail("Expected serviceUnavailable")
        } catch let error as APIError {
            XCTAssertEqual(error, .serviceUnavailable)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testRequest_emptyResponseBody_decodesEmpty() async {
        let client = makeClient()
        MockURLProtocol.responseHandler = { _ in (self.makeResponse(statusCode: 200), Data()) }

        do {
            let result: EmptyResponse = try await client.request("/v1/test", method: .get, body: nil)
            XCTAssertNotNil(result)
        } catch {
            XCTFail("Empty body should not throw: \(error)")
        }
    }

    func testUpload_emptyResponseBody_succeeds() async {
        let client = makeClient()
        MockURLProtocol.responseHandler = { _ in (self.makeResponse(statusCode: 200), Data()) }

        do {
            let result: EmptyResponse = try await client.upload("https://storage.local/upload", data: Data(repeating: 1, count: 10), mimeType: "image/jpeg", parameters: nil)
            XCTAssertNotNil(result)
        } catch {
            XCTFail("Empty upload body should not throw: \(error)")
        }
    }

    func testUpload_413_throwsUploadTooLarge() async {
        let client = makeClient()
        MockURLProtocol.responseHandler = { _ in (self.makeResponse(statusCode: 413), nil) }

        do {
            let _: EmptyResponse = try await client.upload("https://storage.local/upload", data: Data(), mimeType: "image/jpeg", parameters: nil)
            XCTFail("Expected uploadTooLarge")
        } catch let error as APIError {
            XCTAssertEqual(error, .uploadTooLarge)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testUpload_415_throwsUnsupportedMediaType() async {
        let client = makeClient()
        MockURLProtocol.responseHandler = { _ in (self.makeResponse(statusCode: 415), nil) }

        do {
            let _: EmptyResponse = try await client.upload("https://storage.local/upload", data: Data(), mimeType: "video/bad", parameters: nil)
            XCTFail("Expected unsupportedMediaType")
        } catch let error as APIError {
            XCTAssertEqual(error, .unsupportedMediaType)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testRequest_networkError_mapsToNetworkError() async {
        let client = makeClient()
        MockURLProtocol.responseHandler = { _ in throw URLError(.notConnectedToInternet) }

        do {
            let _: EmptyResponse = try await client.request("/v1/test", method: .get, body: nil)
            XCTFail("Expected networkError")
        } catch let error as APIError {
            if case .networkError = error {
            } else {
                XCTFail("Expected networkError, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testRequest_authToken_addsAuthorizationHeader() async {
        let client = makeClient()
        await client.setAuthToken("test-jwt-token")
        var capturedRequest: URLRequest?

        MockURLProtocol.responseHandler = { request in
            capturedRequest = request
            return (self.makeResponse(statusCode: 200, body: Data("{}".utf8)), Data("{}".utf8))
        }

        let _: EmptyResponse = try await client.request("/v1/test", method: .get, body: nil)
        let authHeader = capturedRequest?.value(forHTTPHeaderField: "Authorization")
        XCTAssertEqual(authHeader, "Bearer test-jwt-token")
    }

    func testRequest_clearedToken_noAuthorizationHeader() async {
        let client = makeClient()
        await client.setAuthToken("token")
        await client.clearAuthToken()
        var capturedRequest: URLRequest?

        MockURLProtocol.responseHandler = { request in
            capturedRequest = request
            return (self.makeResponse(statusCode: 200, body: Data("{}".utf8)), Data("{}".utf8))
        }

        let _: EmptyResponse = try await client.request("/v1/test", method: .get, body: nil)
        let authHeader = capturedRequest?.value(forHTTPHeaderField: "Authorization")
        XCTAssertNil(authHeader)
    }
}
