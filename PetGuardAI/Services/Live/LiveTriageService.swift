import Foundation

actor LiveTriageService: TriageServiceProtocol {
    private let apiClient: APIClientProtocol
    private let retryExecutor = RetryExecutor()

    init(apiClient: APIClientProtocol) {
        self.apiClient = apiClient
    }

    func createSignedUploadURL(petId: UUID, fileName: String, contentType: String, fileSizeBytes: Int, mediaType: MediaType) async throws -> CreateUploadURLResponse {
        let request = CreateUploadURLRequest(
            fileName: fileName,
            contentType: contentType,
            fileSizeBytes: fileSizeBytes,
            mediaType: mediaType.rawValue
        )
        return try await apiClient.request(
            "/v1/pets/\(petId.uuidString)/media/upload-url",
            method: .post,
            body: request
        )
    }

    func uploadMedia(to uploadURL: String, data: Data, contentType: String) async throws {
        let result: EmptyResponse = try await retryExecutor.execute(strategy: .upload, isUpload: true) {
            try await self.apiClient.upload(
                uploadURL,
                data: data,
                mimeType: contentType,
                parameters: nil
            )
        }
        _ = result
    }

    func createAnalysisJob(petId: UUID, request: CreateAnalysisRequest) async throws -> CreateAnalysisResponse {
        return try await apiClient.request(
            "/v1/pets/\(petId.uuidString)/analyses",
            method: .post,
            body: request
        )
    }

    func pollAnalysisJob(analysisId: String) async throws -> AnalysisJobStatus {
        let pollingConfig = PollingConfig()
        let deadline = Date().addingTimeInterval(pollingConfig.maxPollingDuration)
        var attempt = 0

        while Date() < deadline {
            attempt += 1
            let status: AnalysisJobStatus = try await apiClient.request(
                "/v1/analyses/\(analysisId)",
                method: .get,
                body: nil as String?
            )

            switch status.status {
            case .completed, .failed, .timeout, .cancelled:
                return status
            case .queued, .processing:
                let delay = pollingConfig.delay(forAttempt: attempt)
                try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }
        }

        throw APIError.analysisTimeout
    }

    func fetchAnalysisResult(analysisId: String, petId: UUID) async throws -> TriageResult {
        let response: TriageResultResponse = try await apiClient.request(
            "/v1/analyses/\(analysisId)/result",
            method: .get,
            body: nil as String?
        )
        return TriageResult.fromAPIResponse(response, petId: petId)
    }

    func submitTriage(
        pet: Pet,
        mediaData: Data?,
        mediaType: MediaType?,
        answers: [SymptomQuestion]
    ) async throws -> TriageResult {
        // Step 1: Create signed upload URL and upload media
        var storagePath: String? = nil
        if let data = mediaData, let type = mediaType {
            let uploadURLResponse = try await createSignedUploadURL(
                petId: pet.id,
                fileName: "\(pet.name.lowercased())_triage.\(type == .image ? "jpg" : "mp4")",
                contentType: type == .image ? "image/jpeg" : "video/mp4",
                fileSizeBytes: data.count,
                mediaType: type
            )

            try await uploadMedia(
                to: uploadURLResponse.uploadURL,
                data: data,
                contentType: uploadURLResponse.headers.contentType
            )

            storagePath = uploadURLResponse.storagePath
        }

        // Step 2: Create analysis job
        let symptoms = answers.map { question in
            SymptomAnswer(
                category: question.category.rawValue,
                question: question.text,
                answer: question.options[question.selectedOptionIndex ?? 0],
                severity: question.selectedOptionIndex ?? 0
            )
        }

        let request = CreateAnalysisRequest(
            storagePath: storagePath,
            mediaType: mediaType?.rawValue,
            symptoms: symptoms,
            petContext: PetContext(
                species: pet.species.rawValue,
                breed: pet.breed,
                ageYears: pet.age,
                weightKg: pet.weightInKg
            ),
            idempotencyKey: UUID().uuidString
        )

        let job = try await createAnalysisJob(petId: pet.id, request: request)

        // Step 3: Poll until completion
        let finalStatus = try await pollAnalysisJob(analysisId: job.analysisId)

        guard finalStatus.status == .completed else {
            if finalStatus.status == .timeout {
                throw APIError.analysisTimeout
            }
            throw APIError.analysisFailed(message: finalStatus.statusMessage ?? "Analysis did not complete")
        }

        // Step 4: Fetch result
        return try await fetchAnalysisResult(analysisId: job.analysisId, petId: pet.id)
    }
}

private struct EmptyResponse: Decodable {}
