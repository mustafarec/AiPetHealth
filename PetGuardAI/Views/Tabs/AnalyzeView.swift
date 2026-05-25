import SwiftUI

struct AnalyzeView: View {
    @EnvironmentObject var subscriptionState: SubscriptionState
    @StateObject private var viewModel = AnalyzeViewModel()

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.currentStep {
                case .selectPet:
                    PetSelectionView(viewModel: viewModel)
                case .captureMedia:
                    MediaCaptureView(viewModel: viewModel)
                case .questionnaire:
                    questionnaireWithQuota
                case .processing:
                    ProcessingView(viewModel: viewModel)
                case .result:
                    if let safe = viewModel.safeResult {
                        SafeTriageResultView(viewModel: viewModel, safeResult: safe)
                    } else if let result = viewModel.triageResult {
                        TriageResultView(viewModel: viewModel, result: result)
                    }
                }
            }
            .sheet(isPresented: $viewModel.showConsentPrompt) {
                ConsentPromptView(viewModel: viewModel)
            }
        }
        .onAppear {
            viewModel.injectSubscriptionState(subscriptionState)
        }
    }

    private var questionnaireWithQuota: some View {
        VStack(spacing: 0) {
            SymptomQuestionnaireView(viewModel: viewModel)

            if !subscriptionState.isSubscribed {
                VStack(spacing: 0) {
                    Divider()
                    FreeAnalysesCounter(
                        remaining: subscriptionState.freeAnalysesRemaining,
                        total: subscriptionState.freeAnalysesTotal,
                        onUpgrade: { subscriptionState.showPaywall = true }
                    )
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(.regularMaterial)
                }
            }
        }
    }
}
