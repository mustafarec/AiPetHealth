import Foundation

protocol TriageServiceProtocol: Sendable {
    func createSignedUploadURL(petId: UUID, fileName: String, contentType: String, fileSizeBytes: Int, mediaType: MediaType) async throws -> CreateUploadURLResponse
    func uploadMedia(to uploadURL: String, data: Data, contentType: String) async throws
    func createAnalysisJob(petId: UUID, request: CreateAnalysisRequest) async throws -> CreateAnalysisResponse
    func pollAnalysisJob(analysisId: String) async throws -> AnalysisJobStatus
    func fetchAnalysisResult(analysisId: String, petId: UUID) async throws -> TriageResult

    func submitTriage(
        pet: Pet,
        mediaData: Data?,
        mediaType: MediaType?,
        answers: [SymptomQuestion]
    ) async throws -> TriageResult
}

enum MediaType: String, Codable {
    case image
    case video
}
