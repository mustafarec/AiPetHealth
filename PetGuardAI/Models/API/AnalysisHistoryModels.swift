import Foundation

struct AnalysisHistoryResponse: Decodable, Sendable {
    let analyses: [AnalysisHistoryItem]
    let total: Int
    let limit: Int
    let offset: Int
}

struct AnalysisHistoryItem: Decodable, Identifiable, Sendable {
    let analysisId: String
    let petId: String
    let petName: String?
    let status: String
    let riskLevel: RiskLevelResponse?
    let visibleSignalsSummary: [String]?
    let createdAt: Date
    let completedAt: Date?

    var id: String { analysisId }

    enum CodingKeys: String, CodingKey {
        case analysisId = "analysis_id"
        case petId = "pet_id"
        case petName = "pet_name"
        case status
        case riskLevel = "risk_level"
        case visibleSignalsSummary = "visible_signals_summary"
        case createdAt = "created_at"
        case completedAt = "completed_at"
    }
}
