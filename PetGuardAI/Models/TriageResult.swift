import Foundation

enum RiskLevel: String, Codable, CaseIterable, Equatable, Sendable {
    case low
    case moderate
    case high
    case emergency

    var displayName: String {
        switch self {
        case .low: return "Low"
        case .moderate: return "Moderate"
        case .high: return "High"
        case .emergency: return "Emergency"
        }
    }

    var systemImageName: String {
        switch self {
        case .low: return "checkmark.shield"
        case .moderate: return "exclamationmark.shield"
        case .high: return "exclamationmark.triangle"
        case .emergency: return "cross.case"
        }
    }

    var isEmergency: Bool {
        self == .emergency
    }
}

struct TriageResult: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let analysisId: String?
    let petId: UUID
    let riskLevel: RiskLevel

    let signals: [SignalDetail]
    let questionBasedRisks: [CategoryRisk]
    let uncertaintyNotes: [UncertaintyDetail]
    let actionItems: [NextActionDetail]
    let tips: [TrainingTipDetail]
    let needsHumanVetReview: Bool
    let metadata: AnalysisMetadata?

    let createdAt: Date

    init(
        id: UUID = UUID(),
        analysisId: String? = nil,
        petId: UUID,
        riskLevel: RiskLevel,
        signals: [SignalDetail],
        questionBasedRisks: [CategoryRisk],
        uncertaintyNotes: [UncertaintyDetail],
        actionItems: [NextActionDetail],
        tips: [TrainingTipDetail] = [],
        needsHumanVetReview: Bool = false,
        metadata: AnalysisMetadata? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.analysisId = analysisId
        self.petId = petId
        self.riskLevel = riskLevel
        self.signals = signals
        self.questionBasedRisks = questionBasedRisks
        self.uncertaintyNotes = uncertaintyNotes
        self.actionItems = actionItems
        self.tips = tips
        self.needsHumanVetReview = needsHumanVetReview
        self.metadata = metadata
        self.createdAt = createdAt
    }

    var isEmergencyCase: Bool { riskLevel.isEmergency }

    var hasTips: Bool { !tips.isEmpty }

    var hasCategoryBreakdown: Bool { !questionBasedRisks.isEmpty }

    var signalsFromAI: [SignalDetail] {
        signals.filter { $0.source == .videoAnalysis || $0.source == .imageAnalysis }
    }

    var signalsFromQuestionnaire: [SignalDetail] {
        signals.filter { $0.source == .questionnaire }
    }
}

struct SignalDetail: Codable, Equatable, Sendable {
    let signal: String
    let confidence: Double?
    let source: SignalSource
    let bodyRegion: String?

    var confidenceText: String? {
        guard let confidence else { return nil }
        return "\(Int(confidence * 100))% confidence"
    }
}

enum SignalSource: String, Codable, Sendable {
    case videoAnalysis = "video_analysis"
    case imageAnalysis = "image_analysis"
    case questionnaire
}

struct CategoryRisk: Codable, Equatable, Identifiable, Sendable {
    var id: String { category }
    let category: String
    let riskLevel: RiskLevel
    let explanation: String
}

struct UncertaintyDetail: Codable, Equatable, Identifiable, Sendable {
    var id: String { category }
    let category: String
    let note: String

    var isOverall: Bool { category == "overall" }
}

struct NextActionDetail: Codable, Equatable, Identifiable, Sendable {
    var id: String { "\(priority)-\(action)" }
    let priority: Int
    let action: String
    let urgency: UrgencyLevel
}

enum UrgencyLevel: String, Codable, Sendable {
    case immediate
    case within2h = "within_2h"
    case within24h = "within_24h"
    case within48h = "within_48h"
    case ongoing

    var displayText: String {
        switch self {
        case .immediate: return "Do now"
        case .within2h: return "Within 2 hours"
        case .within24h: return "Within 24 hours"
        case .within48h: return "Within 48 hours"
        case .ongoing: return "Ongoing"
        }
    }
}

struct TrainingTipDetail: Codable, Equatable, Identifiable, Sendable {
    var id: String { title }
    let title: String
    let description: String
    let applicableSpecies: [String]
    let caution: String?

    var hasCaution: Bool { caution != nil }
}

struct AnalysisMetadata: Codable, Equatable, Sendable {
    let modelName: String
    let modelVersion: String
    let processingTimeMs: Int
    let mediaAnalyzed: Bool
    let questionCount: Int
    let completedAt: Date

    var processingTimeFormatted: String {
        if processingTimeMs >= 1000 {
            return String(format: "%.1fs", Double(processingTimeMs) / 1000.0)
        }
        return "\(processingTimeMs)ms"
    }
}

extension TriageResult {
    static func fromAPIResponse(_ response: TriageResultResponse, petId: UUID) -> TriageResult {
        TriageResult(
            id: UUID(),
            analysisId: response.analysisId,
            petId: petId,
            riskLevel: RiskLevel(rawValue: response.riskLevel.rawValue) ?? .moderate,
            signals: (response.visibleSignals).map { signal in
                SignalDetail(
                    signal: signal.signal,
                    confidence: signal.confidence,
                    source: SignalSource(rawValue: signal.source.rawValue) ?? .questionnaire,
                    bodyRegion: signal.bodyRegion
                )
            },
            questionBasedRisks: (response.questionBasedRisks ?? []).map { risk in
                CategoryRisk(
                    category: risk.category,
                    riskLevel: RiskLevel(rawValue: risk.riskLevel.rawValue) ?? .moderate,
                    explanation: risk.explanation
                )
            },
            uncertaintyNotes: (response.uncertaintyNotes ?? []).map { note in
                UncertaintyDetail(category: note.category, note: note.note)
            },
            actionItems: response.nextActions.map { action in
                NextActionDetail(
                    priority: action.priority,
                    action: action.action,
                    urgency: UrgencyLevel(rawValue: action.urgency.rawValue) ?? .ongoing
                )
            },
            tips: (response.trainingTips ?? []).map { tip in
                TrainingTipDetail(
                    title: tip.title,
                    description: tip.description,
                    applicableSpecies: tip.applicableSpecies,
                    caution: tip.caution
                )
            },
            needsHumanVetReview: response.needsHumanVetReview,
            metadata: response.metadata.map { meta in
                AnalysisMetadata(
                    modelName: meta.modelName,
                    modelVersion: meta.modelVersion,
                    processingTimeMs: meta.processingTimeMs,
                    mediaAnalyzed: meta.mediaAnalyzed,
                    questionCount: meta.questionCount,
                    completedAt: meta.completedAt
                )
            },
            createdAt: response.metadata?.completedAt ?? Date()
        )
    }
}
