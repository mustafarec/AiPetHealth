import Foundation

actor FailingTriageService: TriageServiceProtocol {
    enum FailureMode: Sendable {
        case uploadURLFails(Error)
        case uploadFails(Error)
        case createJobFails(Error)
        case pollReturnsStatus(AnalysisStatus, String?)
        case pollTimesOut
        case fetchResultFails(Error)
        case submitFails(Error)
    }

    private let mode: FailureMode

    init(mode: FailureMode) {
        self.mode = mode
    }

    func createSignedUploadURL(petId: UUID, fileName: String, contentType: String, fileSizeBytes: Int, mediaType: MediaType) async throws -> CreateUploadURLResponse {
        if case .uploadURLFails(let error) = mode { throw error }
        return CreateUploadURLResponse(
            uploadURL: "https://mock.storage/upload",
            storagePath: "private/media/test/file.jpg",
            expiresAt: Date().addingTimeInterval(300),
            headers: UploadHeaders(contentType: contentType, xUpsert: "true")
        )
    }

    func uploadMedia(to uploadURL: String, data: Data, contentType: String) async throws {
        if case .uploadFails(let error) = mode { throw error }
    }

    func createAnalysisJob(petId: UUID, request: CreateAnalysisRequest) async throws -> CreateAnalysisResponse {
        if case .createJobFails(let error) = mode { throw error }
        return CreateAnalysisResponse(
            analysisId: UUID().uuidString,
            status: "queued",
            createdAt: Date(),
            estimatedCompletionSeconds: 30
        )
    }

    func pollAnalysisJob(analysisId: String) async throws -> AnalysisJobStatus {
        switch mode {
        case .pollReturnsStatus(let status, let message):
            return AnalysisJobStatus(
                analysisId: analysisId,
                petId: UUID().uuidString,
                status: status,
                statusMessage: message,
                createdAt: Date().addingTimeInterval(-10),
                startedAt: Date().addingTimeInterval(-5),
                completedAt: status == .completed || status == .failed ? Date() : nil,
                estimatedCompletionSeconds: nil
            )
        case .pollTimesOut:
            throw APIError.analysisTimeout
        default:
            return AnalysisJobStatus(
                analysisId: analysisId,
                petId: UUID().uuidString,
                status: .completed,
                statusMessage: nil,
                createdAt: Date().addingTimeInterval(-5),
                startedAt: Date().addingTimeInterval(-3),
                completedAt: Date(),
                estimatedCompletionSeconds: nil
            )
        }
    }

    func fetchAnalysisResult(analysisId: String, petId: UUID) async throws -> TriageResult {
        if case .fetchResultFails(let error) = mode { throw error }
        return TriageResult(
            analysisId: analysisId,
            petId: petId,
            riskLevel: .low,
            signals: [SignalDetail(signal: "Normal", confidence: 0.9, source: .videoAnalysis, bodyRegion: nil)],
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
            actionItems: [NextActionDetail(priority: 1, action: "Monitor", urgency: .ongoing)],
            needsHumanVetReview: false
        )
    }

    func submitTriage(pet: Pet, mediaData: Data?, mediaType: MediaType?, answers: [SymptomQuestion]) async throws -> TriageResult {
        if case .submitFails(let error) = mode { throw error }
        return TriageResult(
            petId: pet.id,
            riskLevel: .low,
            signals: [],
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test")],
            actionItems: [NextActionDetail(priority: 1, action: "Monitor", urgency: .ongoing)],
            needsHumanVetReview: false
        )
    }
}
