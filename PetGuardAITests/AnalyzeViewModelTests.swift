import XCTest
@testable import PetGuardAI

@MainActor
final class AnalyzeViewModelTests: XCTestCase {

    func testInitialStep_isSelectPet() {
        let viewModel = AnalyzeViewModel()
        XCTAssertEqual(viewModel.currentStep, .selectPet)
    }

    func testSelectPet_setsSelectedPet() {
        let viewModel = AnalyzeViewModel()
        let pet = Pet.sampleDog
        viewModel.selectPet(pet)
        XCTAssertEqual(viewModel.selectedPet, pet)
    }

    func testCanProceedFromPetSelection_whenNoPetSelected_returnsFalse() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = nil
        XCTAssertFalse(viewModel.canProceedFromPetSelection)
    }

    func testCanProceedFromPetSelection_whenPetSelected_returnsTrue() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = Pet.sampleDog
        XCTAssertTrue(viewModel.canProceedFromPetSelection)
    }

    func testGoToNextStep_fromSelectPet_withNoPet_doesNotAdvance() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = nil
        viewModel.goToNextStep()
        XCTAssertEqual(viewModel.currentStep, .selectPet, "Should stay on selectPet when no pet is selected")
    }

    func testGoToNextStep_fromSelectPet_withPetSelected_advancesToCaptureMedia() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = Pet.sampleDog
        viewModel.goToNextStep()
        XCTAssertEqual(viewModel.currentStep, .captureMedia)
    }

    func testGoToNextStep_fromCaptureMedia_advancesToQuestionnaire() {
        let viewModel = AnalyzeViewModel()
        viewModel.currentStep = .captureMedia
        viewModel.goToNextStep()
        XCTAssertEqual(viewModel.currentStep, .questionnaire)
    }

    func testGoToNextStep_fromQuestionnaire_withoutAllAnswers_doesNotAdvance() {
        let viewModel = AnalyzeViewModel()
        viewModel.currentStep = .questionnaire
        viewModel.questions = [SymptomQuestion].standardSet
        viewModel.goToNextStep()
        XCTAssertNotEqual(viewModel.currentStep, .processing, "Should not advance without all answers")
    }

    func testAllQuestionsAnswered_whenNoneAnswered_returnsFalse() {
        let viewModel = AnalyzeViewModel()
        viewModel.questions = [SymptomQuestion].standardSet
        XCTAssertFalse(viewModel.allQuestionsAnswered)
    }

    func testAllQuestionsAnswered_whenAllAnswered_returnsTrue() {
        let viewModel = AnalyzeViewModel()
        viewModel.questions = [SymptomQuestion].standardSet
        for i in viewModel.questions.indices {
            viewModel.answerQuestion(at: i, optionIndex: 0)
        }
        XCTAssertTrue(viewModel.allQuestionsAnswered)
    }

    func testAnswerQuestion_setsSelectedOption() {
        let viewModel = AnalyzeViewModel()
        viewModel.questions = [SymptomQuestion].standardSet
        viewModel.answerQuestion(at: 0, optionIndex: 2)
        XCTAssertEqual(viewModel.questions[0].selectedOptionIndex, 2)
    }

    func testAnswerQuestion_outOfBounds_doesNothing() {
        let viewModel = AnalyzeViewModel()
        viewModel.questions = [SymptomQuestion].standardSet
        viewModel.answerQuestion(at: 999, optionIndex: 1)
        XCTAssertEqual(viewModel.allQuestionsAnswered, false)
    }

    func testGoBack_fromCaptureMedia_returnsToSelectPet() {
        let viewModel = AnalyzeViewModel()
        viewModel.currentStep = .captureMedia
        viewModel.goBack()
        XCTAssertEqual(viewModel.currentStep, .selectPet)
    }

    func testGoBack_fromQuestionnaire_returnsToCaptureMedia() {
        let viewModel = AnalyzeViewModel()
        viewModel.currentStep = .questionnaire
        viewModel.goBack()
        XCTAssertEqual(viewModel.currentStep, .captureMedia)
    }

    func testResetFlow_clearsAllState() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = Pet.sampleDog
        viewModel.currentStep = .questionnaire
        viewModel.selectedMediaData = Data()
        viewModel.questions = []
        viewModel.triageResult = TriageResult(
            petId: UUID(),
            riskLevel: .low,
            signals: [],
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "")],
            actionItems: [NextActionDetail(priority: 1, action: "Test", urgency: .ongoing)],
            needsHumanVetReview: false
        )

        viewModel.resetFlow()

        XCTAssertEqual(viewModel.currentStep, .selectPet)
        XCTAssertNil(viewModel.selectedPet)
        XCTAssertNil(viewModel.selectedMediaData)
        XCTAssertNil(viewModel.triageResult)
        XCTAssertEqual(viewModel.questions.count, [SymptomQuestion].standardSet.count)
    }

    func testConsent_promptShown_whenConsentNotGiven() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = Pet.sampleDog
        viewModel.currentStep = .captureMedia
        viewModel.consentGiven = false

        viewModel.startTriageIfConsented()

        XCTAssertTrue(viewModel.showConsentPrompt)
        XCTAssertEqual(viewModel.currentStep, .captureMedia, "Step should not advance without consent")
    }

    func testConsent_granted_updatesState() {
        let viewModel = AnalyzeViewModel()
        viewModel.grantConsent()
        XCTAssertTrue(viewModel.consentGiven)
        XCTAssertFalse(viewModel.showConsentPrompt)
    }

    func testConsent_granted_allowsProceeding() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = Pet.sampleDog
        viewModel.currentStep = .captureMedia
        viewModel.consentGiven = true

        viewModel.startTriageIfConsented()

        XCTAssertEqual(viewModel.currentStep, .questionnaire)
    }
}
