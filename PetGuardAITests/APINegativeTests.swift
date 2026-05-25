import XCTest
@testable import PetGuardAI

final class APINegativeTests: XCTestCase {

    func testUnauthorized401_throwsUnauthorized() async {
        let client = FailingAPIClient(mode: .returnsStatusCode(401, nil))
        do {
            let _: EmptyResponse = try await client.request("/test", method: .get, body: nil)
            XCTFail("Expected unauthorized error")
        } catch let error as APIError {
            XCTAssertEqual(error, .unauthorized)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testForbidden403_throwsForbidden() async {
        let client = FailingAPIClient(mode: .returnsStatusCode(403, nil))
        do {
            let _: EmptyResponse = try await client.request("/test", method: .get, body: nil)
            XCTFail("Expected forbidden error")
        } catch let error as APIError {
            XCTAssertEqual(error, .forbidden)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testNotFound404_throwsNotFound() async {
        let client = FailingAPIClient(mode: .returnsStatusCode(404, nil))
        do {
            let _: EmptyResponse = try await client.request("/test", method: .get, body: nil)
            XCTFail("Expected notFound error")
        } catch let error as APIError {
            XCTAssertEqual(error, .notFound)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testTimeout408_throwsAnalysisTimeout() async {
        let client = FailingAPIClient(mode: .returnsStatusCode(408, nil))
        do {
            let _: EmptyResponse = try await client.request("/test", method: .get, body: nil)
            XCTFail("Expected timeout error")
        } catch let error as APIError {
            XCTAssertTrue(error == .analysisTimeout)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testUploadTooLarge413_throwsError() async {
        let client = FailingAPIClient(mode: .returnsStatusCode(413, nil))
        do {
            let _: EmptyResponse = try await client.upload("/test", data: Data(), mimeType: "image/jpeg", parameters: nil)
            XCTFail("Expected uploadTooLarge error")
        } catch let error as APIError {
            XCTAssertEqual(error, .uploadTooLarge)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testUnsupportedMediaType415_throwsError() async {
        let client = FailingAPIClient(mode: .returnsStatusCode(415, nil))
        do {
            let _: EmptyResponse = try await client.upload("/test", data: Data(), mimeType: "video/mp4", parameters: nil)
            XCTFail("Expected unsupportedMediaType error")
        } catch let error as APIError {
            XCTAssertEqual(error, .unsupportedMediaType)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testValidationError422_mapsToValidationError() async {
        let errorJSON = """
        {"error": {"code": "VALIDATION_ERROR", "message": "Name is required", "details": [], "request_id": "req_1"}}
        """.data(using: .utf8)!
        let client = FailingAPIClient(mode: .returnsStatusCode(422, errorJSON))
        do {
            let _: EmptyResponse = try await client.request("/test", method: .post, body: nil)
            XCTFail("Expected validation error")
        } catch let error as APIError {
            if case .validationError(let msg) = error {
                XCTAssertTrue(msg.contains("Name is required"))
            } else {
                XCTFail("Expected validationError, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testAnalysisFailed422_mapsToAnalysisFailed() async {
        let errorJSON = """
        {"error": {"code": "ANALYSIS_FAILED", "message": "Model inference error", "details": [], "request_id": "req_2"}}
        """.data(using: .utf8)!
        let client = FailingAPIClient(mode: .returnsStatusCode(422, errorJSON))
        do {
            let _: EmptyResponse = try await client.request("/test", method: .post, body: nil)
            XCTFail("Expected analysis failed error")
        } catch let error as APIError {
            if case .analysisFailed(let msg) = error {
                XCTAssertTrue(msg.contains("Model inference error"))
            } else {
                XCTFail("Expected analysisFailed, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testRateLimited429_throwsRateLimited() async {
        let client = FailingAPIClient(mode: .returnsStatusCode(429, nil))
        do {
            let _: EmptyResponse = try await client.request("/test", method: .get, body: nil)
            XCTFail("Expected rateLimited error")
        } catch let error as APIError {
            if case .rateLimited = error {
            } else {
                XCTFail("Expected rateLimited, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testServerError500_throwsServerError() async {
        let client = FailingAPIClient(mode: .returnsStatusCode(500, nil))
        do {
            let _: EmptyResponse = try await client.request("/test", method: .get, body: nil)
            XCTFail("Expected server error")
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

    func testServiceUnavailable503_throwsServiceUnavailable() async {
        let client = FailingAPIClient(mode: .returnsStatusCode(503, nil))
        do {
            let _: EmptyResponse = try await client.request("/test", method: .get, body: nil)
            XCTFail("Expected serviceUnavailable error")
        } catch let error as APIError {
            XCTAssertEqual(error, .serviceUnavailable)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testNetworkFailure_throwsNetworkError() async {
        let client = FailingAPIClient(mode: .networkFailure)
        do {
            let _: EmptyResponse = try await client.request("/test", method: .get, body: nil)
            XCTFail("Expected network error")
        } catch let error as APIError {
            if case .networkError = error {
            } else {
                XCTFail("Expected networkError, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testInvalidURL_throwsInvalidURL() async {
        let client = FailingAPIClient(mode: .throwsError(APIError.invalidURL))
        do {
            let _: EmptyResponse = try await client.request("/test", method: .get, body: nil)
            XCTFail("Expected invalidURL error")
        } catch let error as APIError {
            XCTAssertEqual(error, .invalidURL)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testMalformedJSON_throwsDecodingError() async {
        let client = FailingAPIClient(mode: .malformedJSON)
        do {
            let _: EmptyResponse = try await client.request("/test", method: .get, body: nil)
            XCTFail("Expected decoding error")
        } catch let error as APIError {
            if case .decodingError = error {
            } else {
                XCTFail("Expected decodingError, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testEmptyBodyOnUpload_succeedsWithoutDecodeError() async {
        let client = FailingAPIClient(mode: .emptyBody)
        do {
            let result: EmptyResponse = try await client.upload("/test", data: Data(), mimeType: "image/jpeg", parameters: nil)
            XCTAssertNotNil(result)
        } catch {
            XCTFail("Empty body upload should not throw: \(error)")
        }
    }

    func testConsentRequiredError_hasDescriptiveMessage() {
        let error: APIError = .consentRequired
        XCTAssertFalse(error.errorDescription?.isEmpty ?? true)
        XCTAssertTrue(error.errorDescription?.contains("consent") ?? false)
    }

    func testForbiddenError_notMappedToConsent() {
        let error: APIError = .forbidden
        XCTAssertNotEqual(error, .consentRequired)
        XCTAssertFalse(error.errorDescription?.contains("consent") ?? true)
    }

    func testServiceUnavailable_hasRetryMessage() {
        let error: APIError = .serviceUnavailable
        XCTAssertTrue(error.errorDescription?.contains("try again") ?? false)
    }
}
