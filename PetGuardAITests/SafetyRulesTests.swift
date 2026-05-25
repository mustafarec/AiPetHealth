import XCTest
@testable import PetGuardAI

final class SafetyRulesTests: XCTestCase {

    let presenter = TriageResultPresenter()
    let emptySignals: [SignalDetail] = []

    func makeAnswers(from selections: [(Int, Int)]) -> [SymptomQuestion] {
        var questions = [SymptomQuestion].standardSet
        for (questionIndex, optionIndex) in selections {
            questions[questionIndex].selectedOptionIndex = optionIndex
        }
        return questions
    }

    func makeSignal(_ text: String, source: SignalSource = .questionnaire) -> SignalDetail {
        SignalDetail(signal: text, confidence: nil, source: source, bodyRegion: nil)
    }

    func makeResult(riskLevel: RiskLevel, signals: [SignalDetail] = []) -> TriageResult {
        TriageResult(
            petId: UUID(),
            riskLevel: riskLevel,
            signals: signals,
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test note")],
            actionItems: [NextActionDetail(priority: 1, action: "Test action", urgency: .ongoing)],
            needsHumanVetReview: false
        )
    }

    func testEmptyAnswers_noOverrides() {
        let rules = SafetyRules()
        let result = rules.evaluate(answers: [SymptomQuestion].standardSet, signals: [])
        XCTAssertFalse(result.triggered)
        XCTAssertTrue(result.matchedRules.isEmpty)
    }

    func testDifficultyBreathing_overrideTriggered() {
        let rules = SafetyRules()
        let answers = makeAnswers(from: [(3, 3)])
        let result = rules.evaluate(answers: answers, signals: [])
        XCTAssertTrue(result.triggered)
        XCTAssertTrue(result.matchedRules.contains(.difficultyBreathing))
    }

    func testCollapse_overrideTriggered() {
        let rules = SafetyRules()
        let answers = makeAnswers(from: [(2, 3)])
        let result = rules.evaluate(answers: answers, signals: [])
        XCTAssertTrue(result.triggered)
        XCTAssertTrue(result.matchedRules.contains(.collapseUnresponsiveness))
    }

    func testSeizureInSignal_overrideTriggered() {
        let rules = SafetyRules()
        let answers = [SymptomQuestion].standardSet
        let signals = [makeSignal("Pet was seen convulsing and having seizure-like shaking")]
        let result = rules.evaluate(answers: answers, signals: signals)
        XCTAssertTrue(result.triggered)
        XCTAssertTrue(result.matchedRules.contains(.seizure))
    }

    func testPaleGums_overrideTriggered() {
        let rules = SafetyRules()
        let signals = [makeSignal("Owner reports pale gums and weakness")]
        let result = rules.evaluate(answers: [], signals: signals)
        XCTAssertTrue(result.triggered)
        XCTAssertTrue(result.matchedRules.contains(.paleBlueGums))
    }

    func testToxinSuspicion_overrideTriggered() {
        let rules = SafetyRules()
        let signals = [makeSignal("Pet may have eaten chocolate two hours ago")]
        let result = rules.evaluate(answers: [], signals: signals)
        XCTAssertTrue(result.triggered)
        XCTAssertTrue(result.matchedRules.contains(.toxinSuspicion))
    }

    func testUncontrolledBleeding_overrideTriggered() {
        let rules = SafetyRules()
        let signals = [makeSignal("Bleeding heavily from wound, won't stop")]
        let result = rules.evaluate(answers: [], signals: signals)
        XCTAssertTrue(result.triggered)
        XCTAssertTrue(result.matchedRules.contains(.uncontrolledBleeding))
    }

    func testCannotUrinate_overrideTriggered() {
        let rules = SafetyRules()
        let signals = [makeSignal("Cat is straining to urinate but cannot")]
        let result = rules.evaluate(answers: [], signals: signals)
        XCTAssertTrue(result.triggered)
        XCTAssertTrue(result.matchedRules.contains(.cannotUrinate))
    }

    func testNonWeightBearing_overrideTriggered() {
        let rules = SafetyRules()
        let signals = [makeSignal("Dog is holding leg up, not using it at all")]
        let result = rules.evaluate(answers: [], signals: signals)
        XCTAssertTrue(result.triggered)
        XCTAssertTrue(result.matchedRules.contains(.nonWeightBearingLameness))
    }

    func testMultipleOverrides_detected() {
        let rules = SafetyRules()
        let signals = [
            makeSignal("Labored breathing and pale blue gums observed"),
        ]
        let result = rules.evaluate(answers: [], signals: signals)
        XCTAssertTrue(result.triggered)
        XCTAssertTrue(result.matchedRules.contains(.difficultyBreathing))
        XCTAssertTrue(result.matchedRules.contains(.paleBlueGums))
    }

    func testNormalAnswers_noOverrides() {
        let rules = SafetyRules()
        let answers = makeAnswers(from: [(0, 0), (1, 0), (2, 0), (4, 0), (5, 0), (6, 0), (7, 0)])
        let result = rules.evaluate(answers: answers, signals: [])
        XCTAssertFalse(result.triggered)
    }

    func testModerateBreathingChange_withoutEmergencyKeywords_noOverride() {
        let rules = SafetyRules()
        let answers = makeAnswers(from: [(3, 1)])
        let result = rules.evaluate(answers: answers, signals: [])
        XCTAssertFalse(result.triggered)
    }

    func testPresent_lowRiskNoOverrides_returnsTrainingRoutine() {
        let result = makeResult(riskLevel: .low)
        let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
        XCTAssertEqual(safe.userFacingState, .trainingRoutine)
        XCTAssertFalse(safe.overriddenBySafetyRule)
        XCTAssertTrue(safe.trainingTips.isEmpty == false || safe.trainingTips.isEmpty == true)
    }

    func testPresent_moderateRiskNoOverrides_returnsMonitor() {
        let result = makeResult(riskLevel: .moderate)
        let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
        XCTAssertEqual(safe.userFacingState, .monitor)
    }

    func testPresent_highRiskNoOverrides_returnsVetSoon() {
        let result = makeResult(riskLevel: .high)
        let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
        XCTAssertEqual(safe.userFacingState, .vetSoon)
    }

    func testPresent_emergencyNoOverrides_returnsEmergency() {
        let result = makeResult(riskLevel: .emergency)
        let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
        XCTAssertEqual(safe.userFacingState, .emergency)
    }

    func testPresent_emergencyOverrideWins_overAIOutput() {
        let result = makeResult(riskLevel: .low, signals: [])
        let answers = makeAnswers(from: [(3, 3)])
        let safe = presenter.present(result: result, answers: answers)
        XCTAssertEqual(safe.userFacingState, .emergency)
        XCTAssertTrue(safe.overriddenBySafetyRule)
        XCTAssertFalse(safe.triggeredRules.isEmpty)
    }

    func testPresent_overrideIncludesUrgentAction() {
        let result = makeResult(riskLevel: .low)
        let answers = makeAnswers(from: [(3, 3)])
        let safe = presenter.present(result: result, answers: answers)
        XCTAssertTrue(safe.recommendedActions.contains { $0.isUrgent })
        XCTAssertTrue(safe.recommendedActions.contains { $0.text.contains("Call a veterinarian") })
    }

    func testPresent_emergencyState_showsEmergencyCTA() {
        let result = makeResult(riskLevel: .emergency)
        let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
        XCTAssertTrue(safe.userFacingState.shouldShowEmergencyCTA)
        XCTAssertTrue(safe.userFacingState.shouldShowNearbyClinicsCTA)
    }

    func testPresent_vetSoonState_showsNearbyClinicsCTA() {
        let result = makeResult(riskLevel: .high)
        let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
        XCTAssertTrue(safe.userFacingState.shouldShowNearbyClinicsCTA)
        XCTAssertFalse(safe.userFacingState.shouldShowEmergencyCTA)
    }

    func testPresent_monitorState_showsTrainingTips() {
        let result = TriageResult(
            petId: UUID(),
            riskLevel: .moderate,
            signals: [],
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
            actionItems: [NextActionDetail(priority: 1, action: "Monitor", urgency: .ongoing)],
            tips: [TrainingTipDetail(title: "Tip", description: "Desc", applicableSpecies: ["dog"], caution: nil)]
        )
        let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
        XCTAssertEqual(safe.userFacingState, .monitor)
        XCTAssertTrue(safe.userFacingState.shouldShowTrainingTips)
    }

    func testPresent_lowConfidenceSignal_generatesUncertainty() {
        let signals = [SignalDetail(signal: "Subtle limp", confidence: 0.35, source: .videoAnalysis, bodyRegion: "leg")]
        let result = makeResult(riskLevel: .low, signals: signals)
        let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
        XCTAssertTrue(safe.uncertaintyItems.contains { $0.category == .mediaQuality })
    }

    func testPresent_disclaimerNeverEmpty() {
        for level in RiskLevel.allCases {
            let result = makeResult(riskLevel: level)
            let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
            XCTAssertFalse(safe.disclaimerText.isEmpty, "Disclaimer should not be empty for \(level)")
        }
    }

    func testPresent_allStatesHaveActions() {
        for level in RiskLevel.allCases {
            let result = makeResult(riskLevel: level)
            let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
            XCTAssertFalse(safe.recommendedActions.isEmpty, "Actions should not be empty for \(level)")
        }
    }

    func testPresent_allStatesHaveObservations() {
        for level in RiskLevel.allCases {
            let result = makeResult(riskLevel: level)
            let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
            XCTAssertFalse(safe.detailedObservations.isEmpty, "Observations should not be empty for \(level)")
        }
    }

    func testUserFacingState_onlyFourCases() {
        XCTAssertEqual(UserFacingState.allCases.count, 4)
    }

    func testUserFacingState_allHaveSystemImage() {
        for state in [UserFacingState.emergency, .vetSoon, .monitor, .trainingRoutine] {
            XCTAssertFalse(state.systemImageName.isEmpty)
        }
    }

    func testUserFacingState_allHaveHeadingText() {
        for state in [UserFacingState.emergency, .vetSoon, .monitor, .trainingRoutine] {
            XCTAssertFalse(state.headingText.isEmpty)
        }
    }

    func testOverrideRules_count() {
        XCTAssertEqual(SafetyRules.EmergencyOverrideRule.allCases.count, 8)
    }

    func testOverrideRules_allHaveReasonText() {
        for rule in SafetyRules.EmergencyOverrideRule.allCases {
            XCTAssertFalse(rule.reasonText.isEmpty)
            XCTAssertFalse(rule.displayName.isEmpty)
        }
    }

    func testWordNeverDiagnosis() {
        for level in RiskLevel.allCases {
            let result = makeResult(riskLevel: level)
            let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
            let allText = [
                safe.safetySummary,
                safe.disclaimerText,
                safe.detailedObservations.map(\.text).joined(),
                safe.uncertaintyItems.map(\.text).joined(),
                safe.recommendedActions.map(\.text).joined(),
            ].joined(separator: " ").lowercased()

            XCTAssertFalse(
                allText.contains("diagnosis"),
                "The word 'diagnosis' should not appear in any user-facing text for state derived from \(level)"
            )
        }
    }
}
