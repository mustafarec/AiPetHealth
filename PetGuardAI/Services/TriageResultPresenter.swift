import Foundation

enum UserFacingState: String, CaseIterable, Equatable, Sendable {
    case emergency = "Emergency"
    case vetSoon = "Vet Soon"
    case monitor = "Monitor"
    case trainingRoutine = "Training / Routine"

    var systemImageName: String {
        switch self {
        case .emergency: return "cross.case.fill"
        case .vetSoon: return "stethoscope"
        case .monitor: return "eye"
        case .trainingRoutine: return "figure.run"
        }
    }

    var colorName: String {
        switch self {
        case .emergency: return "red"
        case .vetSoon: return "orange"
        case .monitor: return "yellow"
        case .trainingRoutine: return "blue"
        }
    }

    var headingText: String {
        switch self {
        case .emergency: return "Seek Emergency Care"
        case .vetSoon: return "Schedule a Vet Visit"
        case .monitor: return "Keep an Eye on Your Pet"
        case .trainingRoutine: return "Routine Check-In"
        }
    }

    var shouldShowEmergencyCTA: Bool {
        self == .emergency
    }

    var shouldShowNearbyClinicsCTA: Bool {
        self == .emergency || self == .vetSoon
    }

    var shouldShowTrainingTips: Bool {
        self == .monitor || self == .trainingRoutine
    }
}

struct SafeTriageResult: Identifiable, Equatable, Sendable {
    let id: UUID
    let analysisId: String?
    let petId: UUID
    let createdAt: Date

    let userFacingState: UserFacingState
    let overriddenBySafetyRule: Bool
    let triggeredRules: [SafetyRules.EmergencyOverrideRule]

    let safetySummary: String
    let detailedObservations: [SafetyObservation]
    let uncertaintyItems: [SafetyUncertainty]
    let recommendedActions: [SafetyAction]
    let trainingTips: [TrainingTipDetail]

    let disclaimerText: String

    let hasMediaQualityIssue: Bool
    let mediaQualityNotes: [String]

    var idValue: UUID { id }
}

struct SafetyObservation: Identifiable, Equatable, Sendable {
    let id: UUID = UUID()
    let text: String
    let source: ObservationSource
}

enum ObservationSource: String, Equatable, Sendable {
    case reported
    case visual
    case combined

    var label: String {
        switch self {
        case .reported: return "You reported"
        case .visual: return "Seen in media"
        case .combined: return "Observed"
        }
    }
}

struct SafetyUncertainty: Identifiable, Equatable, Sendable {
    let id: UUID = UUID()
    let text: String
    let category: UncertaintyCategory
}

enum UncertaintyCategory: String, Equatable, Sendable {
    case overall
    case mediaQuality
    case dataLimitation
    case modelLimitation

    var iconName: String {
        switch self {
        case .overall: return "info.circle"
        case .mediaQuality: return "camera.viewfinder"
        case .dataLimitation: return "text.badge.plus"
        case .modelLimitation: return "cpu"
        }
    }
}

struct SafetyAction: Identifiable, Equatable, Sendable {
    let id: UUID = UUID()
    let priority: Int
    let text: String
    let isUrgent: Bool
}

struct TriageResultPresenter: Sendable {

    private let safetyRules = SafetyRules()

    func present(result: TriageResult, answers: [SymptomQuestion]) -> SafeTriageResult {
        let overrideResult = safetyRules.evaluate(answers: answers, signals: result.signals)

        let rawState: UserFacingState
        if overrideResult.triggered {
            rawState = .emergency
        } else {
            rawState = mapRiskLevelToState(result.riskLevel)
        }

        let state = rawState

        let observations = buildObservations(signals: result.signals, categoryRisks: result.questionBasedRisks)
        let uncertainty = buildUncertainty(notes: result.uncertaintyNotes, signals: result.signals, metadata: result.metadata)
        let actions = buildActions(state: state, originalActions: result.actionItems, overrideTriggered: overrideResult.triggered)
        let mediaNotes = buildMediaQualityNotes(signals: result.signals, metadata: result.metadata)

        return SafeTriageResult(
            id: result.id,
            analysisId: result.analysisId,
            petId: result.petId,
            createdAt: result.createdAt,
            userFacingState: state,
            overriddenBySafetyRule: overrideResult.triggered,
            triggeredRules: overrideResult.matchedRules,
            safetySummary: buildSummary(state: state, overrideResult: overrideResult),
            detailedObservations: observations,
            uncertaintyItems: uncertainty,
            recommendedActions: actions,
            trainingTips: state.shouldShowTrainingTips ? result.tips : [],
            disclaimerText: buildDisclaimer(state: state, overridden: overrideResult.triggered),
            hasMediaQualityIssue: !mediaNotes.isEmpty,
            mediaQualityNotes: mediaNotes
        )
    }

    private func mapRiskLevelToState(_ level: RiskLevel) -> UserFacingState {
        switch level {
        case .emergency: return .emergency
        case .high: return .vetSoon
        case .moderate: return .monitor
        case .low: return .trainingRoutine
        }
    }

    private func buildSummary(
        state: UserFacingState,
        overrideResult: SafetyRules.OverrideResult
    ) -> String {
        if overrideResult.triggered {
            return overrideResult.summary
        }

        switch state {
        case .emergency:
            return "Based on what was observed, your pet may need urgent medical attention. A veterinarian should evaluate your pet as soon as possible."
        case .vetSoon:
            return "There are signs that suggest a veterinary visit would be beneficial. The observations do not indicate an emergency, but a professional evaluation is recommended."
        case .monitor:
            return "Some changes were noted that are worth watching. These signs are not urgent, but keeping track of your pet's condition over the next few days is a good idea."
        case .trainingRoutine:
            return "Your pet appears to be doing well based on what was shared. A few routine suggestions are provided below to help maintain good health."
        }
    }

    private func buildObservations(
        signals: [SignalDetail],
        categoryRisks: [CategoryRisk]
    ) -> [SafetyObservation] {
        var observations: [SafetyObservation] = []

        for signal in signals {
            let source: ObservationSource = switch signal.source {
            case .questionnaire: .reported
            case .videoAnalysis, .imageAnalysis: .visual
            }
            observations.append(SafetyObservation(text: signal.signal, source: source))
        }

        if observations.isEmpty {
            observations.append(SafetyObservation(
                text: "No significant signs were identified from the information provided.",
                source: .combined
            ))
        }

        return observations
    }

    private func buildUncertainty(
        notes: [UncertaintyDetail],
        signals: [SignalDetail],
        metadata: AnalysisMetadata?
    ) -> [SafetyUncertainty] {
        var items: [SafetyUncertainty] = []

        let overallNote = notes.first(where: { $0.category == "overall" })
        if let overall = overallNote {
            items.append(SafetyUncertainty(
                text: overall.note,
                category: .overall
            ))
        } else {
            items.append(SafetyUncertainty(
                text: "This information is for guidance only. It does not replace a veterinarian's examination. A veterinarian should evaluate your pet for any health concerns.",
                category: .overall
            ))
        }

        let aiSignals = signals.filter { $0.source != .questionnaire }
        let hasLowConfidence = aiSignals.contains { signal in
            guard let confidence = signal.confidence else { return false }
            return confidence < 0.5
        }

        if hasLowConfidence {
            items.append(SafetyUncertainty(
                text: "The visible signs in the media were subtle. A follow-up assessment with better conditions may provide more clarity.",
                category: .mediaQuality
            ))
        }

        if metadata?.mediaAnalyzed == false {
            items.append(SafetyUncertainty(
                text: "No media was available for visual analysis. Adding a photo or video can improve the quality of the assessment.",
                category: .mediaQuality
            ))
        }

        return items
    }

    private func buildActions(
        state: UserFacingState,
        originalActions: [NextActionDetail],
        overrideTriggered: Bool
    ) -> [SafetyAction] {
        var actions: [SafetyAction] = []

        if overrideTriggered {
            actions.append(SafetyAction(
                priority: 1,
                text: "Call a veterinarian now or go to the nearest emergency clinic immediately.",
                isUrgent: true
            ))
            actions.append(SafetyAction(
                priority: 2,
                text: "Do not wait — some conditions can worsen quickly.",
                isUrgent: true
            ))
        }

        for item in originalActions {
            let isUrgent = item.urgency == .immediate || item.urgency == .within2h
            actions.append(SafetyAction(
                priority: item.priority + (overrideTriggered ? 10 : 0),
                text: item.action,
                isUrgent: isUrgent
            ))
        }

        if actions.isEmpty {
            actions.append(SafetyAction(
                priority: 1,
                text: "Continue your pet's regular care routine.",
                isUrgent: false
            ))
        }

        return actions.sorted { $0.priority < $1.priority }
    }

    private func buildMediaQualityNotes(
        signals: [SignalDetail],
        metadata: AnalysisMetadata?
    ) -> [String] {
        var notes: [String] = []

        let aiSignals = signals.filter { $0.source != .questionnaire }
        if aiSignals.isEmpty && metadata?.mediaAnalyzed == true {
            return []
        }

        let lowConfidenceSignals = aiSignals.filter { ($0.confidence ?? 1.0) < 0.5 }
        if !lowConfidenceSignals.isEmpty {
            notes.append("Some visual observations had low confidence. Recording in good lighting with a steady camera can improve results.")
        }

        let hasImageQualityNote = signals.contains {
            $0.source == .imageAnalysis && ($0.signal.lowercased().contains("poor lighting") || $0.signal.lowercased().contains("dark") || $0.signal.lowercased().contains("blurry"))
        }
        if hasImageQualityNote {
            notes.append("Lighting conditions may have affected the visual assessment. Consider recording in a well-lit area next time.")
        }

        return notes
    }

    private func buildDisclaimer(
        state: UserFacingState,
        overridden: Bool
    ) -> String {
        var parts: [String] = []

        parts.append("PetGuard AI provides information to help you make decisions about your pet's care. It does not replace a veterinarian's examination.")

        if overridden {
            parts.append("This result was flagged by our safety system because the reported signs may indicate a condition needing urgent attention. The safety system takes precedence over the automated analysis.")
        }

        if state == .emergency {
            parts.append("If you believe your pet is in distress, trust your judgment and seek veterinary care regardless of this result.")
        }

        return parts.joined(separator: " ")
    }
}
