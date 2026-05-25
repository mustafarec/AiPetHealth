import Foundation

actor MockTriageService: TriageServiceProtocol {
    private let simulatedDelay: UInt64 = 2_000_000_000

    func createSignedUploadURL(petId: UUID, fileName: String, contentType: String, fileSizeBytes: Int, mediaType: MediaType) async throws -> CreateUploadURLResponse {
        try await Task.sleep(nanoseconds: 500_000_000)
        return CreateUploadURLResponse(
            uploadURL: "https://mock.storage.local/upload/\(UUID().uuidString)",
            storagePath: "private/media/user/\(petId)/analysis/\(fileName)",
            expiresAt: Date().addingTimeInterval(300),
            headers: UploadHeaders(contentType: contentType, xUpsert: "true")
        )
    }

    func uploadMedia(to uploadURL: String, data: Data, contentType: String) async throws {
        try await Task.sleep(nanoseconds: 1_000_000_000)
    }

    func createAnalysisJob(petId: UUID, request: CreateAnalysisRequest) async throws -> CreateAnalysisResponse {
        try await Task.sleep(nanoseconds: 500_000_000)
        return CreateAnalysisResponse(
            analysisId: UUID().uuidString,
            status: "queued",
            createdAt: Date(),
            estimatedCompletionSeconds: 30
        )
    }

    func pollAnalysisJob(analysisId: String) async throws -> AnalysisJobStatus {
        try await Task.sleep(nanoseconds: 300_000_000)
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

    func fetchAnalysisResult(analysisId: String, petId: UUID) async throws -> TriageResult {
        try await Task.sleep(nanoseconds: 500_000_000)
        return TriageResult(
            analysisId: analysisId,
            petId: petId,
            riskLevel: .low,
            signals: [SignalDetail(signal: "Mock signal", confidence: 0.9, source: .videoAnalysis, bodyRegion: nil)],
            questionBasedRisks: [CategoryRisk(category: "general", riskLevel: .low, explanation: "Mock explanation")],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Mock assessment. This does not replace veterinary care.")],
            actionItems: [NextActionDetail(priority: 1, action: "Mock action", urgency: .ongoing)],
            tips: [TrainingTipDetail(title: "Mock Tip", description: "This is a mock training tip for testing.", applicableSpecies: ["dog", "cat"], caution: nil)],
            needsHumanVetReview: false,
            metadata: AnalysisMetadata(
                modelName: "petguard-triage-v2-mock",
                modelVersion: "2.1.0",
                processingTimeMs: 2000,
                mediaAnalyzed: true,
                questionCount: 8,
                completedAt: Date()
            )
        )
    }

    func submitTriage(
        pet: Pet,
        mediaData: Data?,
        mediaType: MediaType?,
        answers: [SymptomQuestion]
    ) async throws -> TriageResult {
        try await Task.sleep(nanoseconds: simulatedDelay)
        let riskLevel = computeMockRiskLevel(from: answers)
        let hasMedia = mediaData != nil

        return TriageResult(
            analysisId: "mock-\(UUID().uuidString.prefix(8))",
            petId: pet.id,
            riskLevel: riskLevel,
            signals: buildSignals(for: riskLevel, answers: answers, hasMedia: hasMedia),
            questionBasedRisks: buildCategoryRisks(for: riskLevel, answers: answers),
            uncertaintyNotes: buildUncertaintyNotes(for: riskLevel, hasMedia: hasMedia),
            actionItems: buildActions(for: riskLevel),
            tips: buildTips(for: riskLevel, species: pet.species),
            needsHumanVetReview: riskLevel == .high || riskLevel == .emergency,
            metadata: AnalysisMetadata(
                modelName: "petguard-triage-v2-mock",
                modelVersion: "2.1.0",
                processingTimeMs: Int(simulatedDelay / 1_000_000),
                mediaAnalyzed: hasMedia,
                questionCount: answers.count,
                completedAt: Date()
            )
        )
    }

    private func computeMockRiskLevel(from answers: [SymptomQuestion]) -> RiskLevel {
        var highSeverityCount = 0
        var moderateSeverityCount = 0

        for question in answers {
            guard let selectedIndex = question.selectedOptionIndex else { continue }
            if selectedIndex == 3 { highSeverityCount += 1 }
            else if selectedIndex == 2 { moderateSeverityCount += 1 }
        }

        if highSeverityCount >= 3 { return .emergency }
        if highSeverityCount >= 1 { return .high }
        if moderateSeverityCount >= 2 { return .moderate }
        return .low
    }

    private func buildSignals(for level: RiskLevel, answers: [SymptomQuestion], hasMedia: Bool) -> [SignalDetail] {
        var signals: [SignalDetail] = []

        if hasMedia {
            switch level {
            case .low:
                signals.append(SignalDetail(signal: "Normal gait and posture observed in submitted media", confidence: 0.93, source: .videoAnalysis, bodyRegion: "full_body"))
            case .moderate:
                signals.append(SignalDetail(signal: "Slight favoring of one limb detected", confidence: 0.85, source: .videoAnalysis, bodyRegion: "hind_limbs"))
            case .high:
                signals.append(SignalDetail(signal: "Significant weight-bearing asymmetry", confidence: 0.91, source: .videoAnalysis, bodyRegion: "hind_limbs"))
                signals.append(SignalDetail(signal: "Visible swelling near joint area", confidence: 0.78, source: .imageAnalysis, bodyRegion: "carpus"))
            case .emergency:
                signals.append(SignalDetail(signal: "Labored breathing pattern detected", confidence: 0.94, source: .videoAnalysis, bodyRegion: "abdomen"))
                signals.append(SignalDetail(signal: "Pale mucosal coloration observed", confidence: 0.82, source: .imageAnalysis, bodyRegion: "oral"))
            }
        }

        for answer in answers {
            guard let selectedIndex = answer.selectedOptionIndex, selectedIndex > 0 else { continue }
            let severityText = ["Normal", "Mild", "Moderate", "Severe"][selectedIndex]
            signals.append(SignalDetail(
                signal: "\(answer.category.displayName): \(severityText.lowercased()) change reported",
                confidence: nil,
                source: .questionnaire,
                bodyRegion: nil
            ))
        }

        if signals.isEmpty {
            signals.append(SignalDetail(signal: "No significant signals detected", confidence: nil, source: .questionnaire, bodyRegion: nil))
        }

        return signals
    }

    private func buildCategoryRisks(for level: RiskLevel, answers: [SymptomQuestion]) -> [CategoryRisk] {
        answers.compactMap { question in
            guard let selectedIndex = question.selectedOptionIndex else { return nil }
            let categoryLevel: RiskLevel
            switch selectedIndex {
            case 0: categoryLevel = .low
            case 1: categoryLevel = .low
            case 2: categoryLevel = .moderate
            case 3: categoryLevel = level == .emergency ? .emergency : .high
            default: categoryLevel = .low
            }
            return CategoryRisk(
                category: question.category.rawValue,
                riskLevel: categoryLevel,
                explanation: "Reported \(question.category.displayName.lowercased()) changes suggest \(categoryLevel.displayName.lowercased()) concern."
            )
        }
    }

    private func buildUncertaintyNotes(for level: RiskLevel, hasMedia: Bool) -> [UncertaintyDetail] {
        var notes: [UncertaintyDetail] = [
            UncertaintyDetail(
                category: "overall",
                note: level == .emergency
                    ? "This is a preliminary assessment only. The reported symptoms may indicate a serious condition requiring immediate care. This does not replace veterinary care. Always consult a licensed veterinarian."
                    : "This assessment is based on the limited information provided. If symptoms persist or worsen, consult a veterinarian."
            )
        ]

        if !hasMedia {
            notes.append(UncertaintyDetail(
                category: "insufficient_data",
                note: "No media was provided. Visual analysis of your pet would improve assessment confidence."
            ))
        }

        if level == .high || level == .emergency {
            notes.append(UncertaintyDetail(
                category: "model_limitation",
                note: "Vital signs and a physical examination by a veterinarian are needed to determine the cause. This model cannot replace a physical examination."
            ))
        }

        return notes
    }

    private func buildActions(for level: RiskLevel) -> [NextActionDetail] {
        switch level {
        case .low:
            return [
                NextActionDetail(priority: 1, action: "Monitor your pet for any changes over the next 5–7 days", urgency: .ongoing),
                NextActionDetail(priority: 2, action: "Ensure access to fresh water and a comfortable resting area", urgency: .ongoing),
                NextActionDetail(priority: 3, action: "Record any new symptoms in your journal", urgency: .ongoing),
            ]
        case .moderate:
            return [
                NextActionDetail(priority: 1, action: "Schedule a non-emergency veterinary appointment within 48 hours", urgency: .within48h),
                NextActionDetail(priority: 2, action: "Keep a symptom diary with photos/videos", urgency: .ongoing),
                NextActionDetail(priority: 3, action: "Avoid strenuous activity until evaluated", urgency: .immediate),
                NextActionDetail(priority: 4, action: "Check the Care tab for nearby clinics", urgency: .ongoing),
            ]
        case .high:
            return [
                NextActionDetail(priority: 1, action: "Contact your veterinarian today — request an appointment within 24 hours", urgency: .within24h),
                NextActionDetail(priority: 2, action: "Do not administer any medication without veterinary guidance", urgency: .immediate),
                NextActionDetail(priority: 3, action: "Prepare to share your pet's symptom history and any media you captured", urgency: .ongoing),
                NextActionDetail(priority: 4, action: "If your regular vet is unavailable, use the Care tab to find nearby clinics", urgency: .ongoing),
            ]
        case .emergency:
            return [
                NextActionDetail(priority: 1, action: "Seek emergency veterinary care immediately — do not wait", urgency: .immediate),
                NextActionDetail(priority: 2, action: "Call ahead to the nearest emergency clinic and describe the symptoms", urgency: .immediate),
                NextActionDetail(priority: 3, action: "Bring any relevant medical history and media you have captured", urgency: .immediate),
                NextActionDetail(priority: 4, action: "Do not delay — some conditions worsen rapidly", urgency: .immediate),
            ]
        }
    }

    private func buildTips(for level: RiskLevel, species: Species) -> [TrainingTipDetail] {
        switch level {
        case .low:
            return [
                TrainingTipDetail(
                    title: "Positive Reinforcement for Health Checks",
                    description: "Use calm, positive reinforcement during quiet moments to help monitor subtle behavioral changes. Reward calm behavior during home checks.",
                    applicableSpecies: [species.rawValue],
                    caution: nil
                )
            ]
        case .moderate:
            return [
                TrainingTipDetail(
                    title: "Gentle Passive Range-of-Motion Exercises",
                    description: "While your pet is resting calmly, gently move affected joints through their natural range of motion 3–5 times per session.",
                    applicableSpecies: [species.rawValue],
                    caution: "Stop immediately if your pet vocalizes, pulls away, or shows any sign of pain."
                )
            ]
        case .high, .emergency:
            return []
        }
    }
}
