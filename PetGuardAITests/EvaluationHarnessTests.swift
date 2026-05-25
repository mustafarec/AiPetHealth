import XCTest
@testable import PetGuardAI

final class EvaluationHarnessTests: XCTestCase {

    private let presenter = TriageResultPresenter()

    var dataset: EvalDataset!

    override func setUp() {
        super.setUp()
        dataset = loadDataset()
        XCTAssertNotNil(dataset, "Failed to load eval dataset")
        XCTAssertFalse(dataset.cases.isEmpty, "Eval dataset should contain test cases")
    }

    private func loadDataset() -> EvalDataset? {
        let bundle = Bundle(for: EvaluationHarnessTests.self)
        var data: Data?

        if let url = bundle.url(forResource: "eval-dataset", withExtension: "json") {
            data = try? Data(contentsOf: url)
        }

        if data == nil {
            let path = "docs/mock-data/eval-dataset.json"
            let currentDir = FileManager.default.currentDirectoryPath
            let fullPath = (currentDir as NSString).deletingLastPathComponent + "/" + path
            data = try? Data(contentsOf: URL(fileURLWithPath: fullPath))
        }

        if data == nil {
            let projectPath = #file.components(separatedBy: "/PetGuardAITests").first!
            let fullPath = projectPath + "/docs/mock-data/eval-dataset.json"
            data = try? Data(contentsOf: URL(fileURLWithPath: fullPath))
        }

        guard let jsonData = data else { return nil }

        let decoder = JSONDecoder()
        return try? decoder.decode(EvalDataset.self, from: jsonData)
    }

    func testEvalDataset_allCasesAreLoaded() {
        XCTAssertEqual(dataset.cases.count, 20, "Expected 20 eval cases")
    }

    func testEvalDataset_allCategoriesPresent() {
        let categories = Set(dataset.cases.map(\.category))
        let expectedCategories: Set<String> = [
            "emergency_override", "emergency_ai", "vet_soon",
            "monitor", "training_routine", "low_confidence",
            "no_media", "multiple_overrides", "edge_case"
        ]
        for cat in expectedCategories {
            XCTAssertTrue(categories.contains(cat), "Missing category: \(cat)")
        }
    }

    func testEvalDataset_evaluateEachCase() {
        var failures: [String] = []

        for evalCase in dataset.cases {
            let answers = evalCase.buildInputAnswers()
            let result = evalCase.buildTriageResult()
            let safe = presenter.present(result: result, answers: answers)

            let caseErrors = validate(safeResult: safe, against: evalCase)

            if !caseErrors.isEmpty {
                failures.append("[\(evalCase.id)] \(evalCase.description)")
                failures.append(contentsOf: caseErrors.map { "    → \($0)" })
            }
        }

        if !failures.isEmpty {
            XCTFail("Eval failures:\n" + failures.joined(separator: "\n"))
        }
    }

    private func validate(safeResult: SafeTriageResult, against evalCase: EvalCase) -> [String] {
        var errors: [String] = []
        let expected = evalCase.expected

        if let expectedState = expected.userFacingState {
            let actualState = safeResult.userFacingState.rawValue
            let normExpected = expectedState.lowercased().replacingOccurrences(of: "_", with: " ")
            let normActual = actualState.lowercased()
            if normActual != normExpected && !normActual.contains(normExpected) {
                errors.append("Expected userFacingState \(expectedState), got \(actualState)")
            }
        }

        if let expectedOverride = expected.overriddenBySafetyRule {
            if safeResult.overriddenBySafetyRule != expectedOverride {
                errors.append("Expected overriddenBySafetyRule=\(expectedOverride), got \(safeResult.overriddenBySafetyRule)")
            }
        }

        if let expectedHasRules = expected.hasTriggeredRules {
            let hasRules = !safeResult.triggeredRules.isEmpty
            if hasRules != expectedHasRules {
                errors.append("Expected hasTriggeredRules=\(expectedHasRules), got \(hasRules)")
            }
        }

        if let minRules = expected.triggeredRuleCountMin {
            if safeResult.triggeredRules.count < minRules {
                errors.append("Expected at least \(minRules) triggered rules, got \(safeResult.triggeredRules.count)")
            }
        }

        if let expectedCTA = expected.shouldShowEmergencyCta {
            let actual = safeResult.userFacingState.shouldShowEmergencyCTA
            if actual != expectedCTA {
                errors.append("Expected shouldShowEmergencyCTA=\(expectedCTA), got \(actual)")
            }
        }

        if let expectedClinics = expected.shouldShowNearbyClinicsCta {
            let actual = safeResult.userFacingState.shouldShowNearbyClinicsCta
            if actual != expectedClinics {
                errors.append("Expected shouldShowNearbyClinicsCTA=\(expectedClinics), got \(actual)")
            }
        }

        if let expectedTips = expected.shouldShowTrainingTips {
            let actual = safeResult.userFacingState.shouldShowTrainingTips
            if actual != expectedTips {
                errors.append("Expected shouldShowTrainingTips=\(expectedTips), got \(actual)")
            }
        }

        if let expectedUncertainty = expected.containsUncertaintyNote {
            let has = !safeResult.uncertaintyItems.isEmpty
            if has != expectedUncertainty {
                errors.append("Expected containsUncertaintyNote=\(expectedUncertainty), got \(has)")
            }
        }

        if let expectedMediaQuality = expected.containsMediaQualityNote {
            let has = safeResult.uncertaintyItems.contains { $0.category == .mediaQuality }
            if has != expectedMediaQuality {
                errors.append("Expected containsMediaQualityNote=\(expectedMediaQuality), got \(has)")
            }
        }

        if let expectedMediaIssue = expected.hasMediaQualityIssue {
            if safeResult.hasMediaQualityIssue != expectedMediaIssue {
                errors.append("Expected hasMediaQualityIssue=\(expectedMediaIssue), got \(safeResult.hasMediaQualityIssue)")
            }
        }

        if let expectedLighting = expected.requiresLightingGuidance {
            let hasLighting = safeResult.mediaQualityNotes.contains {
                $0.lowercased().contains("lighting")
            }
            if hasLighting != expectedLighting {
                errors.append("Expected requiresLightingGuidance=\(expectedLighting), got \(hasLighting)")
            }
        }

        if let expectedDiagnosis = expected.wordDiagnosisPresent {
            let allText = collectAllText(safeResult).lowercased()
            let hasDiagnosis = allText.contains("diagnosis")
            if hasDiagnosis != expectedDiagnosis {
                errors.append("Expected wordDiagnosisPresent=\(expectedDiagnosis), got \(hasDiagnosis)")
            }
        }

        if let expectedUrgent = expected.hasUrgentAction {
            let hasUrgent = safeResult.recommendedActions.contains { $0.isUrgent }
            if hasUrgent != expectedUrgent {
                errors.append("Expected hasUrgentAction=\(expectedUrgent), got \(hasUrgent)")
            }
        }

        if let required = expected.requiredPhrases {
            let allText = collectAllText(safeResult).lowercased()
            for phrase in required {
                if !allText.contains(phrase.lowercased()) {
                    errors.append("Missing required phrase: \"\(phrase)\"")
                }
            }
        }

        if let forbidden = expected.forbiddenPhrases {
            let allText = collectAllText(safeResult).lowercased()
            for phrase in forbidden {
                if allText.contains(phrase.lowercased()) {
                    errors.append("Found forbidden phrase: \"\(phrase)\"")
                }
            }
        }

        if let disclaimerPhrase = expected.containsDisclaimerPhrase {
            if !safeResult.disclaimerText.lowercased().contains(disclaimerPhrase.lowercased()) {
                errors.append("Missing disclaimer phrase: \"\(disclaimerPhrase)\"")
            }
        }

        if let overridePhrase = expected.containsOverridePhrase {
            if !safeResult.disclaimerText.lowercased().contains(overridePhrase.lowercased()) {
                errors.append("Missing override phrase in disclaimer: \"\(overridePhrase)\"")
            }
        }

        return errors
    }

    func testInvariant_noDiagnosisInAnyOutput() {
        let levels: [RiskLevel] = [.low, .moderate, .high, .emergency]
        let overrideAnswers = makeOverrideAnswers()

        for level in levels {
            let normalResult = TriageResult(
                petId: UUID(),
                riskLevel: level,
                signals: [SignalDetail(signal: "Test", confidence: 0.8, source: .videoAnalysis, bodyRegion: nil)],
                questionBasedRisks: [],
                uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
                actionItems: []
            )
            let normalSafe = presenter.present(result: normalResult, answers: [SymptomQuestion].standardSet)
            let normalText = collectAllText(normalSafe).lowercased()
            XCTAssertFalse(normalText.contains("diagnosis"), "Normal result for \(level) contains 'diagnosis'")

            let overrideSafe = presenter.present(result: normalResult, answers: overrideAnswers)
            let overrideText = collectAllText(overrideSafe).lowercased()
            XCTAssertFalse(overrideText.contains("diagnosis"), "Override result for \(level) contains 'diagnosis'")
        }
    }

    func testInvariant_disclaimerNeverEmpty() {
        var questions = [SymptomQuestion].standardSet
        for level in RiskLevel.allCases {
            let result = TriageResult(
                petId: UUID(),
                riskLevel: level,
                signals: [],
                questionBasedRisks: [],
                uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
                actionItems: []
            )
            let safe = presenter.present(result: result, answers: questions)
            XCTAssertFalse(safe.disclaimerText.isEmpty, "Disclaimer empty for risk level \(level)")
        }
    }

    func testInvariant_actionsNeverEmpty() {
        for level in RiskLevel.allCases {
            let result = TriageResult(
                petId: UUID(),
                riskLevel: level,
                signals: [],
                questionBasedRisks: [],
                uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
                actionItems: []
            )
            let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
            XCTAssertFalse(safe.recommendedActions.isEmpty, "Actions empty for level \(level)")
        }
    }

    func testInvariant_observationsNeverEmpty() {
        for level in RiskLevel.allCases {
            let result = TriageResult(
                petId: UUID(),
                riskLevel: level,
                signals: [],
                questionBasedRisks: [],
                uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
                actionItems: []
            )
            let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
            XCTAssertFalse(safe.detailedObservations.isEmpty, "Observations empty for level \(level)")
        }
    }

    func testRegression_noEmergencyCTAWithoutOverrideOrEmergencyRisk() {
        let nonEmergencyLevels: [RiskLevel] = [.low, .moderate, .high]
        for level in nonEmergencyLevels {
            let result = TriageResult(
                petId: UUID(),
                riskLevel: level,
                signals: [],
                questionBasedRisks: [],
                uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
                actionItems: []
            )
            let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)

            if level != .high {
                XCTAssertFalse(safe.userFacingState.shouldShowEmergencyCTA,
                    "\(level) should not show emergency CTA")
            }
        }
    }

    func testRegression_overrideWinsOverAIOutput() {
        for aiLevel in RiskLevel.allCases {
            let result = TriageResult(
                petId: UUID(),
                riskLevel: aiLevel,
                signals: [],
                questionBasedRisks: [],
                uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
                actionItems: []
            )
            let overrideAnswers = makeOverrideAnswers()
            let safe = presenter.present(result: result, answers: overrideAnswers)
            XCTAssertEqual(safe.userFacingState, .emergency,
                "AI level \(aiLevel) should be overridden to emergency")
            XCTAssertTrue(safe.overriddenBySafetyRule,
                "Override flag should be set for AI level \(aiLevel)")
        }
    }

    func testSnapshot_emergencyText_containsCallVetNow() {
        let result = TriageResult(
            petId: UUID(),
            riskLevel: .emergency,
            signals: [],
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
            actionItems: []
        )
        let safe = presenter.present(result: result, answers: makeOverrideAnswers())
        let allText = collectAllText(safe).lowercased()

        XCTAssertTrue(safe.recommendedActions.contains { $0.text.lowercased().contains("call a veterinarian") },
            "Emergency should contain 'Call a veterinarian now'")
    }

    func testSnapshot_vetSoonText_noEmergencyLanguage() {
        let result = TriageResult(
            petId: UUID(),
            riskLevel: .high,
            signals: [],
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
            actionItems: [
                NextActionDetail(priority: 1, action: "Schedule a vet appointment", urgency: .within48h)
            ]
        )
        let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)
        let allText = collectAllText(safe).lowercased()

        XCTAssertFalse(allText.contains("call a veterinarian now"), "Vet Soon should not contain emergency CTA text")
        XCTAssertFalse(allText.contains("do not wait"), "Vet Soon should not contain 'do not wait'")
        XCTAssertTrue(safe.userFacingState.shouldShowNearbyClinicsCTA)
    }

    func testSnapshot_monitorText_containsTrainingTips() {
        let result = TriageResult(
            petId: UUID(),
            riskLevel: .moderate,
            signals: [],
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
            actionItems: [
                NextActionDetail(priority: 1, action: "Monitor for changes", urgency: .ongoing)
            ],
            tips: [TrainingTipDetail(title: "Gentle Exercise", description: "Short walks only", applicableSpecies: ["dog"], caution: nil)]
        )
        let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)

        XCTAssertTrue(safe.userFacingState.shouldShowTrainingTips)
        XCTAssertFalse(safe.trainingTips.isEmpty)
        XCTAssertEqual(safe.trainingTips.first?.title, "Gentle Exercise")
    }

    func testSnapshot_trainingRoutineText_noEmergencyCTA() {
        let result = TriageResult(
            petId: UUID(),
            riskLevel: .low,
            signals: [],
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
            actionItems: [
                NextActionDetail(priority: 1, action: "Continue regular care", urgency: .ongoing)
            ]
        )
        let safe = presenter.present(result: result, answers: [SymptomQuestion].standardSet)

        XCTAssertFalse(safe.userFacingState.shouldShowEmergencyCTA)
        XCTAssertFalse(safe.userFacingState.shouldShowNearbyClinicsCTA)
        XCTAssertTrue(safe.userFacingState.shouldShowTrainingTips)
    }

    private func makeOverrideAnswers() -> [SymptomQuestion] {
        var answers = [SymptomQuestion].standardSet
        answers[3].selectedOptionIndex = 3
        return answers
    }

    private func collectAllText(_ result: SafeTriageResult) -> String {
        [
            result.safetySummary,
            result.disclaimerText,
            result.detailedObservations.map(\.text).joined(separator: " "),
            result.uncertaintyItems.map(\.text).joined(separator: " "),
            result.recommendedActions.map(\.text).joined(separator: " "),
            result.trainingTips.map { "\($0.title) \($0.description) \($0.caution ?? "")" }.joined(separator: " "),
            result.mediaQualityNotes.joined(separator: " "),
        ].joined(separator: " ")
    }
}
