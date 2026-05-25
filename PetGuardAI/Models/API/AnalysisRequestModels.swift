import Foundation

struct CreateAnalysisRequest: Encodable, Sendable {
    let storagePath: String?
    let mediaType: String?
    let symptoms: [SymptomAnswer]
    let petContext: PetContext
    let idempotencyKey: String

    enum CodingKeys: String, CodingKey {
        case storagePath = "storage_path"
        case mediaType = "media_type"
        case symptoms
        case petContext = "pet_context"
        case idempotencyKey = "idempotency_key"
    }
}

struct SymptomAnswer: Encodable, Sendable {
    let category: String
    let question: String
    let answer: String
    let severity: Int
}

struct PetContext: Encodable, Sendable {
    let species: String
    let breed: String
    let ageYears: Int
    let weightKg: Double

    enum CodingKeys: String, CodingKey {
        case species, breed
        case ageYears = "age_years"
        case weightKg = "weight_kg"
    }
}

struct CreateAnalysisResponse: Decodable, Sendable {
    let analysisId: String
    let status: String
    let createdAt: Date
    let estimatedCompletionSeconds: Int?

    enum CodingKeys: String, CodingKey {
        case analysisId = "analysis_id"
        case status
        case createdAt = "created_at"
        case estimatedCompletionSeconds = "estimated_completion_seconds"
    }
}

struct AnalysisJobStatus: Decodable, Sendable {
    let analysisId: String
    let petId: String
    let status: AnalysisStatus
    let statusMessage: String?
    let createdAt: Date
    let startedAt: Date?
    let completedAt: Date?
    let estimatedCompletionSeconds: Int?

    enum CodingKeys: String, CodingKey {
        case analysisId = "analysis_id"
        case petId = "pet_id"
        case status
        case statusMessage = "status_message"
        case createdAt = "created_at"
        case startedAt = "started_at"
        case completedAt = "completed_at"
        case estimatedCompletionSeconds = "estimated_completion_seconds"
    }
}

enum AnalysisStatus: String, Decodable, Sendable {
    case queued
    case processing
    case completed
    case failed
    case timeout
    case cancelled
}
