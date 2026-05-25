import Foundation
import SwiftUI
import PhotosUI

enum AnalyzeStep: Equatable {
    case selectPet
    case captureMedia
    case questionnaire
    case processing
    case result(TriageResult)
}

@MainActor
final class AnalyzeViewModel: ObservableObject {
    @Published var currentStep: AnalyzeStep = .selectPet
    @Published var selectedPet: Pet?
    @Published var pets: [Pet] = [Pet.sampleDog, Pet.sampleCat]
    @Published var selectedPhotoItem: PhotosPickerItem?
    @Published var selectedMediaData: Data?
    @Published var selectedMediaType: MediaType?
    @Published var questions: [SymptomQuestion] = [SymptomQuestion].standardSet
    @Published var triageResult: TriageResult?
    @Published var safeResult: SafeTriageResult?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var consentGiven: Bool = false
    @Published var showConsentPrompt: Bool = false

    private let triageService: TriageServiceProtocol
    private let presenter = TriageResultPresenter()
    private var subscriptionState: SubscriptionState?

    init(triageService: TriageServiceProtocol = MockTriageService()) {
        self.triageService = triageService
    }

    func injectSubscriptionState(_ state: SubscriptionState) {
        self.subscriptionState = state
    }

    var canProceedFromPetSelection: Bool { selectedPet != nil }

    var canProceedFromMedia: Bool {
        true
    }

    var allQuestionsAnswered: Bool {
        questions.allSatisfy { $0.selectedOptionIndex != nil }
    }

    var freeAnalysesRemaining: Int {
        subscriptionState?.freeAnalysesRemaining ?? 0
    }

    var isPremiumUser: Bool {
        subscriptionState?.isSubscribed ?? true
    }

    func selectPet(_ pet: Pet) {
        selectedPet = pet
    }

    func goToNextStep() {
        switch currentStep {
        case .selectPet:
            guard selectedPet != nil else { return }
            currentStep = .captureMedia
        case .captureMedia:
            currentStep = .questionnaire
        case .questionnaire:
            guard allQuestionsAnswered else { return }
            handleSubmitRequest()
        case .processing:
            break
        case .result:
            break
        }
    }

    func goBack() {
        switch currentStep {
        case .selectPet:
            break
        case .captureMedia:
            currentStep = .selectPet
        case .questionnaire:
            currentStep = .captureMedia
        case .processing:
            break
        case .result:
            break
        }
    }

    func resetFlow() {
        currentStep = .selectPet
        selectedPet = nil
        selectedPhotoItem = nil
        selectedMediaData = nil
        selectedMediaType = nil
        questions = [SymptomQuestion].standardSet
        triageResult = nil
        safeResult = nil
        errorMessage = nil
    }

    func answerQuestion(at index: Int, optionIndex: Int) {
        guard questions.indices.contains(index) else { return }
        questions[index].selectedOptionIndex = optionIndex
    }

    func loadMedia(from item: PhotosPickerItem) {
        Task {
            selectedPhotoItem = item
            if let data = try? await item.loadTransferable(type: Data.self) {
                selectedMediaData = data
                selectedMediaType = .image
            }
        }
    }

    func startTriageIfConsented() {
        if !consentGiven {
            showConsentPrompt = true
            return
        }
        goToNextStep()
    }

    func grantConsent() {
        consentGiven = true
        showConsentPrompt = false
    }

    func handleSubmitRequest() {
        guard let subState = subscriptionState else {
            proceedToProcessing()
            return
        }

        if subState.isSubscribed {
            proceedToProcessing()
            return
        }

        if subState.freeAnalysesRemaining > 0 {
            proceedToProcessing()
        } else {
            subState.showPaywall = true
        }
    }

    private func proceedToProcessing() {
        currentStep = .processing
        submitTriage()
    }

    private func submitTriage() {
        guard let pet = selectedPet else { return }
        isLoading = true
        errorMessage = nil

        Task {
            do {
                let result = try await triageService.submitTriage(
                    pet: pet,
                    mediaData: selectedMediaData,
                    mediaType: selectedMediaType,
                    answers: questions
                )
                triageResult = result
                let safe = presenter.present(result: result, answers: questions)
                safeResult = safe

                if !isPremiumUser {
                    _ = subscriptionState?.consumeFreeAnalysis()
                }

                currentStep = .result(result)
                isLoading = false
            } catch {
                errorMessage = error.localizedDescription
                isLoading = false
                currentStep = .questionnaire
            }
        }
    }
}
