import XCTest
@testable import PetGuardAI

final class MockTriageServiceTests: XCTestCase {

    func testSubmitTriage_returnsResultWithCorrectPetId() async throws {
        let service = MockTriageService()
        let pet = Pet.sampleDog
        var questions = [SymptomQuestion].standardSet
        for i in questions.indices { questions[i].selectedOptionIndex = 0 }

        let result = try await service.submitTriage(
            pet: pet,
            mediaData: nil,
            mediaType: nil,
            answers: questions
        )

        XCTAssertEqual(result.petId, pet.id)
    }

    func testSubmitTriage_withAllLowSelections_returnsLowRisk() async throws {
        let service = MockTriageService()
        let pet = Pet.sampleDog
        var questions = [SymptomQuestion].standardSet
        for i in questions.indices { questions[i].selectedOptionIndex = 0 }

        let result = try await service.submitTriage(
            pet: pet,
            mediaData: nil,
            mediaType: nil,
            answers: questions
        )

        XCTAssertEqual(result.riskLevel, .low)
    }

    func testSubmitTriage_withHighSeverityAnswers_returnsHighRisk() async throws {
        let service = MockTriageService()
        let pet = Pet.sampleDog
        var questions = [SymptomQuestion].standardSet
        for i in questions.indices { questions[i].selectedOptionIndex = 3 }

        let result = try await service.submitTriage(
            pet: pet,
            mediaData: nil,
            mediaType: nil,
            answers: questions
        )

        XCTAssertTrue(
            result.riskLevel == .emergency || result.riskLevel == .high,
            "Expected emergency or high, got \(result.riskLevel)"
        )
    }

    func testSubmitTriage_lowRisk_hasTips() async throws {
        let service = MockTriageService()
        let pet = Pet.sampleDog
        var questions = [SymptomQuestion].standardSet
        for i in questions.indices { questions[i].selectedOptionIndex = 0 }

        let result = try await service.submitTriage(
            pet: pet,
            mediaData: nil,
            mediaType: nil,
            answers: questions
        )

        XCTAssertTrue(result.hasTips, "Low risk should include training tips")
    }

    func testSubmitTriage_emergencyRisk_hasNoTips() async throws {
        let service = MockTriageService()
        let pet = Pet.sampleDog
        var questions = [SymptomQuestion].standardSet
        for i in questions.indices { questions[i].selectedOptionIndex = 3 }

        let result = try await service.submitTriage(
            pet: pet,
            mediaData: nil,
            mediaType: nil,
            answers: questions
        )

        XCTAssertFalse(result.hasTips, "Emergency should not include training tips")
    }

    func testSubmitTriage_resultHasUncertaintyNotes() async throws {
        let service = MockTriageService()
        let pet = Pet.sampleDog
        var questions = [SymptomQuestion].standardSet
        for i in questions.indices { questions[i].selectedOptionIndex = 0 }

        let result = try await service.submitTriage(
            pet: pet,
            mediaData: nil,
            mediaType: nil,
            answers: questions
        )

        XCTAssertFalse(result.uncertaintyNotes.isEmpty)
        XCTAssertTrue(result.uncertaintyNotes.contains(where: { $0.category == "overall" }))
    }

    func testSubmitTriage_resultHasActionItems() async throws {
        let service = MockTriageService()
        let pet = Pet.sampleDog
        var questions = [SymptomQuestion].standardSet
        for i in questions.indices { questions[i].selectedOptionIndex = 0 }

        let result = try await service.submitTriage(
            pet: pet,
            mediaData: nil,
            mediaType: nil,
            answers: questions
        )

        XCTAssertFalse(result.actionItems.isEmpty)
        XCTAssertTrue(result.actionItems.allSatisfy { $0.priority > 0 })
    }

    func testSubmitTriage_highRisk_needsHumanVetReview() async throws {
        let service = MockTriageService()
        let pet = Pet.sampleDog
        var questions = [SymptomQuestion].standardSet
        for i in questions.indices { questions[i].selectedOptionIndex = 3 }

        let result = try await service.submitTriage(
            pet: pet,
            mediaData: nil,
            mediaType: nil,
            answers: questions
        )

        XCTAssertTrue(result.needsHumanVetReview, "High/emergency should flag for human vet review")
    }

    func testSubmitTriage_resultHasMetadata() async throws {
        let service = MockTriageService()
        let pet = Pet.sampleDog
        var questions = [SymptomQuestion].standardSet
        for i in questions.indices { questions[i].selectedOptionIndex = 0 }

        let result = try await service.submitTriage(
            pet: pet,
            mediaData: nil,
            mediaType: nil,
            answers: questions
        )

        XCTAssertNotNil(result.metadata)
        XCTAssertEqual(result.metadata?.questionCount, [SymptomQuestion].standardSet.count)
    }

    func testSubmitTriage_resultHasSignals() async throws {
        let service = MockTriageService()
        let pet = Pet.sampleDog
        var questions = [SymptomQuestion].standardSet
        for i in questions.indices { questions[i].selectedOptionIndex = 0 }

        let result = try await service.submitTriage(
            pet: pet,
            mediaData: nil,
            mediaType: nil,
            answers: questions
        )

        XCTAssertFalse(result.signals.isEmpty)
    }

    func testSubmitTriage_signalsDistinguishSource() async throws {
        let service = MockTriageService()
        let pet = Pet.sampleDog
        var questions = [SymptomQuestion].standardSet
        for i in questions.indices { questions[i].selectedOptionIndex = 0 }

        let result = try await service.submitTriage(
            pet: pet,
            mediaData: nil,
            mediaType: nil,
            answers: questions
        )

        let aiSignals = result.signals.filter { $0.source != .questionnaire }
        let questionnaireSignals = result.signals.filter { $0.source == .questionnaire }

        XCTAssertTrue(questionnaireSignals.count > 0, "Should have questionnaire-sourced signals")
        // Without media, AI signals may be zero — that's correct behavior
        XCTAssertTrue(aiSignals.isEmpty, "No media submitted, so no AI-detected signals expected")
    }
}
