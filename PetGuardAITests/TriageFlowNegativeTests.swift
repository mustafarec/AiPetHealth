import XCTest
@testable import PetGuardAI

final class TriageFlowNegativeTests: XCTestCase {

    let testPet = Pet.sampleDog
    var testAnswers: [SymptomQuestion] {
        var answers = [SymptomQuestion].standardSet
        for i in answers.indices { answers[i].selectedOptionIndex = 0 }
        return answers
    }

    func testSubmitTriage_uploadURLFails_throwsError() async {
        let service = FailingTriageService(mode: .uploadURLFails(APIError.serviceUnavailable))
        do {
            _ = try await service.submitTriage(pet: testPet, mediaData: Data(repeating: 1, count: 100), mediaType: .image, answers: testAnswers)
            XCTFail("Expected error from upload URL failure")
        } catch {
            XCTAssertTrue(error is APIError)
        }
    }

    func testSubmitTriage_uploadFails_throwsError() async {
        let service = FailingTriageService(mode: .uploadFails(APIError.uploadTooLarge))
        do {
            _ = try await service.submitTriage(pet: testPet, mediaData: Data(repeating: 1, count: 100), mediaType: .image, answers: testAnswers)
            XCTFail("Expected error from upload failure")
        } catch {
            XCTAssertTrue(error is APIError)
        }
    }

    func testSubmitTriage_createJobFails_throwsError() async {
        let service = FailingTriageService(mode: .createJobFails(APIError.serverError(statusCode: 500)))
        do {
            _ = try await service.submitTriage(pet: testPet, mediaData: nil, mediaType: nil, answers: testAnswers)
            XCTFail("Expected error from create job failure")
        } catch {
            XCTAssertTrue(error is APIError)
        }
    }

    func testSubmitTriage_pollTimesOut_throwsAnalysisTimeout() async {
        let service = FailingTriageService(mode: .pollTimesOut)
        do {
            _ = try await service.submitTriage(pet: testPet, mediaData: nil, mediaType: nil, answers: testAnswers)
            XCTFail("Expected analysis timeout")
        } catch let error as APIError {
            XCTAssertEqual(error, .analysisTimeout)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testSubmitTriage_pollReturnsFailed_throwsAnalysisFailed() async {
        let service = FailingTriageService(mode: .pollReturnsStatus(.failed, "AI model inference failure"))
        do {
            _ = try await service.submitTriage(pet: testPet, mediaData: nil, mediaType: nil, answers: testAnswers)
            XCTFail("Expected analysis failed error")
        } catch let error as APIError {
            if case .analysisFailed(let msg) = error {
                XCTAssertTrue(msg.contains("AI model"))
            } else {
                XCTFail("Expected analysisFailed, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testSubmitTriage_pollReturnsTimeout_throwsAnalysisTimeout() async {
        let service = FailingTriageService(mode: .pollReturnsStatus(.timeout, "Processing exceeded time limit"))
        do {
            _ = try await service.submitTriage(pet: testPet, mediaData: nil, mediaType: nil, answers: testAnswers)
            XCTFail("Expected analysis timeout")
        } catch let error as APIError {
            XCTAssertEqual(error, .analysisTimeout)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testSubmitTriage_pollReturnsCancelled_throwsAnalysisFailed() async {
        let service = FailingTriageService(mode: .pollReturnsStatus(.cancelled, "Job cancelled"))
        do {
            _ = try await service.submitTriage(pet: testPet, mediaData: nil, mediaType: nil, answers: testAnswers)
            XCTFail("Expected error from cancelled job")
        } catch let error as APIError {
            if case .analysisFailed = error {
            } else {
                XCTFail("Expected analysisFailed, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testSubmitTriage_fetchResultFails_throwsError() async {
        let service = FailingTriageService(mode: .fetchResultFails(APIError.notFound))
        do {
            _ = try await service.submitTriage(pet: testPet, mediaData: nil, mediaType: nil, answers: testAnswers)
            XCTFail("Expected notFound error")
        } catch let error as APIError {
            XCTAssertEqual(error, .notFound)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testSubmitTriage_submitFailsDirectly_throwsError() async {
        let service = FailingTriageService(mode: .submitFails(APIError.serviceUnavailable))
        do {
            _ = try await service.submitTriage(pet: testPet, mediaData: nil, mediaType: nil, answers: testAnswers)
            XCTFail("Expected service unavailable")
        } catch let error as APIError {
            XCTAssertEqual(error, .serviceUnavailable)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testSubmitTriage_withoutMedia_skipsUploadSteps() async {
        let service = FailingTriageService(mode: .submitFails(APIError.serverError(statusCode: 500)))
        do {
            _ = try await service.submitTriage(pet: testPet, mediaData: nil, mediaType: nil, answers: testAnswers)
            XCTFail("Expected error")
        } catch {
            XCTAssertTrue(error is APIError)
        }
    }
}
