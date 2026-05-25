import Foundation

struct EvalDataset: Decodable {
    let datasetVersion: String
    let description: String
    let cases: [EvalCase]

    enum CodingKeys: String, CodingKey {
        case datasetVersion = "dataset_version"
        case description
        case cases
    }
}

struct EvalCase: Decodable, Identifiable {
    let id: String
    let description: String
    let category: String
    let input: EvalInput
    let expected: EvalExpected
}

struct EvalInput: Decodable {
    let riskLevel: String
    let answers: [EvalAnswer]
    let signals: [EvalSignal]
    let mediaAnalyzed: Bool

    enum CodingKeys: String, CodingKey {
        case riskLevel = "risk_level"
        case answers
        case signals
        case mediaAnalyzed = "media_analyzed"
    }
}

struct EvalAnswer: Decodable {
    let questionIndex: Int
    let optionIndex: Int

    enum CodingKeys: String, CodingKey {
        case questionIndex = "question_index"
        case optionIndex = "option_index"
    }
}

struct EvalSignal: Decodable {
    let text: String
    let source: String
    let confidence: Double?
    let bodyRegion: String?

    enum CodingKeys: String, CodingKey {
        case text
        case source
        case confidence
        case bodyRegion = "body_region"
    }
}

struct EvalExpected: Decodable {
    let userFacingState: String?
    let overriddenBySafetyRule: Bool?
    let hasTriggeredRules: Bool?
    let triggeredRuleCountMin: Int?
    let shouldShowEmergencyCta: Bool?
    let shouldShowNearbyClinicsCta: Bool?
    let shouldShowTrainingTips: Bool?
    let containsUncertaintyNote: Bool?
    let containsDisclaimerPhrase: String?
    let containsOverridePhrase: String?
    let wordDiagnosisPresent: Bool?
    let hasUrgentAction: Bool?
    let hasMediaQualityIssue: Bool?
    let containsMediaQualityNote: Bool?
    let requiresLightingGuidance: Bool?
    let requiredPhrases: [String]?
    let forbiddenPhrases: [String]?

    enum CodingKeys: String, CodingKey {
        case userFacingState = "user_facing_state"
        case overriddenBySafetyRule = "overridden_by_safety_rule"
        case hasTriggeredRules = "has_triggered_rules"
        case triggeredRuleCountMin = "triggered_rule_count_min"
        case shouldShowEmergencyCta = "should_show_emergency_cta"
        case shouldShowNearbyClinicsCta = "should_show_nearby_clinics_cta"
        case shouldShowTrainingTips = "should_show_training_tips"
        case containsUncertaintyNote = "contains_uncertainty_note"
        case containsDisclaimerPhrase = "contains_disclaimer_phrase"
        case containsOverridePhrase = "contains_override_phrase"
        case wordDiagnosisPresent = "word_diagnosis_present"
        case hasUrgentAction = "has_urgent_action"
        case hasMediaQualityIssue = "has_media_quality_issue"
        case containsMediaQualityNote = "contains_media_quality_note"
        case requiresLightingGuidance = "requires_lighting_guidance"
        case requiredPhrases = "required_phrases"
        case forbiddenPhrases = "forbidden_phrases"
    }
}

extension EvalCase {
    func buildInputAnswers() -> [SymptomQuestion] {
        var questions = [SymptomQuestion].standardSet
        for answer in input.answers {
            guard questions.indices.contains(answer.questionIndex) else { continue }
            questions[answer.questionIndex].selectedOptionIndex = answer.optionIndex
        }
        return questions
    }

    func buildInputSignals() -> [SignalDetail] {
        input.signals.map { signal in
            SignalDetail(
                signal: signal.text,
                confidence: signal.confidence,
                source: SignalSource(rawValue: signal.source) ?? .questionnaire,
                bodyRegion: signal.bodyRegion
            )
        }
    }

    var inputRiskLevel: RiskLevel {
        RiskLevel(rawValue: input.riskLevel) ?? .low
    }

    func buildTriageResult() -> TriageResult {
        TriageResult(
            petId: UUID(),
            riskLevel: inputRiskLevel,
            signals: buildInputSignals(),
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test note")],
            actionItems: [],
            tips: [TrainingTipDetail(title: "Test Tip", description: "Test", applicableSpecies: ["dog"], caution: nil)],
            needsHumanVetReview: false,
            metadata: AnalysisMetadata(
                modelName: "eval",
                modelVersion: "1.0.0",
                processingTimeMs: 1000,
                mediaAnalyzed: input.mediaAnalyzed,
                questionCount: input.answers.count,
                completedAt: Date()
            )
        )
    }
}
