import Foundation

struct TriageResultResponse: Decodable, Sendable {
    let analysisId: String
    let petId: String
    let status: String
    let riskLevel: RiskLevelResponse
    let visibleSignals: [VisibleSignal]
    let questionBasedRisks: [QuestionBasedRisk]?
    let uncertaintyNotes: [UncertaintyNote]?
    let nextActions: [NextActionResponse]
    let trainingTips: [TrainingTipResponse]?
    let needsHumanVetReview: Bool
    let metadata: TriageMetadata?

    enum CodingKeys: String, CodingKey {
        case analysisId = "analysis_id"
        case petId = "pet_id"
        case status
        case riskLevel = "risk_level"
        case visibleSignals = "visible_signals"
        case questionBasedRisks = "question_based_risks"
        case uncertaintyNotes = "uncertainty_notes"
        case nextActions = "next_actions"
        case trainingTips = "training_tips"
        case needsHumanVetReview = "needs_human_vet_review"
        case metadata
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        analysisId = try container.decode(String.self, forKey: .analysisId)
        petId = try container.decode(String.self, forKey: .petId)
        status = try container.decode(String.self, forKey: .status)
        riskLevel = try container.decode(RiskLevelResponse.self, forKey: .riskLevel)
        visibleSignals = try container.decodeIfPresent([VisibleSignal].self, forKey: .visibleSignals) ?? []
        questionBasedRisks = try container.decodeIfPresent([QuestionBasedRisk].self, forKey: .questionBasedRisks)
        uncertaintyNotes = try container.decodeIfPresent([UncertaintyNote].self, forKey: .uncertaintyNotes)
        nextActions = try container.decodeIfPresent([NextActionResponse].self, forKey: .nextActions) ?? []
        trainingTips = try container.decodeIfPresent([TrainingTipResponse].self, forKey: .trainingTips)
        needsHumanVetReview = try container.decodeIfPresent(Bool.self, forKey: .needsHumanVetReview) ?? false
        metadata = try container.decodeIfPresent(TriageMetadata.self, forKey: .metadata)
    }
}

enum RiskLevelResponse: String, Decodable, Sendable {
    case low
    case moderate
    case high
    case emergency
}

struct VisibleSignal: Decodable, Sendable {
    let signal: String
    let confidence: Double?
    let source: APISignalSource
    let bodyRegion: String?

    enum CodingKeys: String, CodingKey {
        case signal, confidence, source
        case bodyRegion = "body_region"
    }
}

enum APISignalSource: String, Decodable, Sendable {
    case videoAnalysis = "video_analysis"
    case imageAnalysis = "image_analysis"
    case questionnaire
}

struct QuestionBasedRisk: Decodable, Sendable {
    let category: String
    let riskLevel: RiskLevelResponse
    let explanation: String

    enum CodingKeys: String, CodingKey {
        case category
        case riskLevel = "risk_level"
        case explanation
    }
}

struct UncertaintyNote: Decodable, Sendable {
    let category: String
    let note: String
}

struct NextActionResponse: Decodable, Sendable {
    let priority: Int
    let action: String
    let urgency: APIUrgencyLevel
}

enum APIUrgencyLevel: String, Decodable, Sendable {
    case immediate
    case within2h = "within_2h"
    case within24h = "within_24h"
    case within48h = "within_48h"
    case ongoing
}

struct TrainingTipResponse: Decodable, Sendable {
    let title: String
    let description: String
    let applicableSpecies: [String]
    let caution: String?

    enum CodingKeys: String, CodingKey {
        case title, description
        case applicableSpecies = "applicable_species"
        case caution
    }
}

struct TriageMetadata: Decodable, Sendable {
    let modelName: String
    let modelVersion: String
    let processingTimeMs: Int
    let mediaAnalyzed: Bool
    let questionCount: Int
    let completedAt: Date

    enum CodingKeys: String, CodingKey {
        case modelName = "model_name"
        case modelVersion = "model_version"
        case processingTimeMs = "processing_time_ms"
        case mediaAnalyzed = "media_analyzed"
        case questionCount = "question_count"
        case completedAt = "completed_at"
    }
}
