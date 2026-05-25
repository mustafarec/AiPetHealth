import XCTest
@testable import PetGuardAI

@MainActor
final class AnalyzeViewModelNegativeTests: XCTestCase {

    func testGoToNextStep_fromSelectPet_withNoPet_doesNotAdvance() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = nil
        viewModel.goToNextStep()
        XCTAssertEqual(viewModel.currentStep, .selectPet)
    }

    func testGoToNextStep_fromQuestionnaire_withMissingAnswers_doesNotAdvance() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = Pet.sampleDog
        viewModel.currentStep = .questionnaire
        viewModel.questions = [SymptomQuestion].standardSet
        viewModel.goToNextStep()
        XCTAssertNotEqual(viewModel.currentStep, .processing, "Should not advance without all answers")
    }

    func testGoToNextStep_fromQuestionnaire_allAnswered_advances() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = Pet.sampleDog
        viewModel.currentStep = .questionnaire
        viewModel.questions = [SymptomQuestion].standardSet
        for i in viewModel.questions.indices { viewModel.answerQuestion(at: i, optionIndex: 0) }
        viewModel.injectSubscriptionState(subscriptionStateWithQuota(3))
        viewModel.goToNextStep()
        XCTAssertEqual(viewModel.currentStep, .processing)
    }

    func testHandleSubmitRequest_noConsent_showsConsentPrompt() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = Pet.sampleDog
        viewModel.currentStep = .captureMedia
        viewModel.consentGiven = false
        viewModel.startTriageIfConsented()
        XCTAssertTrue(viewModel.showConsentPrompt)
    }

    func testHandleSubmitRequest_consentGiven_advances() {
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = Pet.sampleDog
        viewModel.currentStep = .captureMedia
        viewModel.consentGiven = true
        viewModel.startTriageIfConsented()
        XCTAssertEqual(viewModel.currentStep, .questionnaire)
    }

    func testHandleSubmitRequest_quotaExhausted_showsPaywall() {
        let subState = subscriptionStateWithQuota(0)
        let viewModel = AnalyzeViewModel()
        viewModel.selectedPet = Pet.sampleDog
        viewModel.currentStep = .questionnaire
        viewModel.questions = [SymptomQuestion].standardSet
        for i in viewModel.questions.indices { viewModel.answerQuestion(at: i, optionIndex: 0) }
        viewModel.injectSubscriptionState(subState)

        viewModel.handleSubmitRequest()

        XCTAssertTrue(subState.showPaywall)
        XCTAssertNotEqual(viewModel.currentStep, .processing, "Should not proceed when paywall is shown")
    }

    func testSubmitTriage_serviceThrows_staysOnQuestionnaire() {
        let failingService = FailingTriageService(mode: .submitFails(APIError.serverError(statusCode: 500)))
        let viewModel = AnalyzeViewModel(triageService: failingService)
        viewModel.selectedPet = Pet.sampleDog
        viewModel.currentStep = .questionnaire
        viewModel.questions = [SymptomQuestion].standardSet
        for i in viewModel.questions.indices { viewModel.answerQuestion(at: i, optionIndex: 0) }
        viewModel.injectSubscriptionState(subscriptionStateWithQuota(10))

        viewModel.goToNextStep()

        let expectation = XCTestExpectation(description: "Wait for async submit")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            XCTAssertNotNil(viewModel.errorMessage)
            XCTAssertEqual(viewModel.currentStep, .questionnaire)
            XCTAssertFalse(viewModel.isLoading)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 2.0)
    }

    func testResetFlow_clearsErrorState() {
        let viewModel = AnalyzeViewModel()
        viewModel.errorMessage = "Some error"
        viewModel.selectedPet = Pet.sampleDog
        viewModel.resetFlow()

        XCTAssertNil(viewModel.errorMessage)
        XCTAssertNil(viewModel.selectedPet)
        XCTAssertEqual(viewModel.currentStep, .selectPet)
    }

    func testConsentRevoked_repromptsOnNextAnalyze() {
        let viewModel = AnalyzeViewModel()
        viewModel.grantConsent()
        XCTAssertTrue(viewModel.consentGiven)

        viewModel.resetFlow()
        viewModel.selectedPet = Pet.sampleDog
        viewModel.consentGiven = false
        viewModel.currentStep = .captureMedia
        viewModel.startTriageIfConsented()
        XCTAssertTrue(viewModel.showConsentPrompt)
    }

    func testIsLoadingReset_onError() {
        let failingService = FailingTriageService(mode: .submitFails(APIError.networkError(underlying: URLError(.notConnectedToInternet))))
        let viewModel = AnalyzeViewModel(triageService: failingService)
        viewModel.selectedPet = Pet.sampleDog
        viewModel.currentStep = .questionnaire
        viewModel.questions = [SymptomQuestion].standardSet
        for i in viewModel.questions.indices { viewModel.answerQuestion(at: i, optionIndex: 0) }
        viewModel.injectSubscriptionState(subscriptionStateWithQuota(10))
        viewModel.isLoading = true

        viewModel.goToNextStep()

        let expectation = XCTestExpectation(description: "Wait for async")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            XCTAssertFalse(viewModel.isLoading, "isLoading should be reset after error")
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 2.0)
    }

    private func subscriptionStateWithQuota(_ quota: Int) -> SubscriptionState {
        let service = MockSubscriptionService(isSubscribed: false, freeAnalyses: quota)
        return SubscriptionState(subscriptionService: service)
    }
}
