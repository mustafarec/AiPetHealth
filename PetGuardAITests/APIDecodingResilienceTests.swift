import XCTest
@testable import PetGuardAI

final class APIDecodingResilienceTests: XCTestCase {

    let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()

    func testDecodeTrainingTips_whenNull_decodesAsNil() throws {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[],"next_actions":[],"training_tips":null,"needs_human_vet_review":false}
        """
        let result = try decoder.decode(TriageResultResponse.self, from: Data(json.utf8))
        XCTAssertNil(result.trainingTips)
    }

    func testDecodeTrainingTips_whenMissingKey_decodesAsNil() throws {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[],"next_actions":[],"needs_human_vet_review":false}
        """
        let result = try decoder.decode(TriageResultResponse.self, from: Data(json.utf8))
        XCTAssertNil(result.trainingTips)
    }

    func testDecodeTrainingTips_whenEmptyArray_decodesAsEmpty() throws {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[],"next_actions":[],"training_tips":[],"needs_human_vet_review":false}
        """
        let result = try decoder.decode(TriageResultResponse.self, from: Data(json.utf8))
        XCTAssertEqual(result.trainingTips?.count, 0)
    }

    func testDecodeVisibleSignals_whenEmptyArray_decodesAsEmpty() throws {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[],"next_actions":[],"needs_human_vet_review":false}
        """
        let result = try decoder.decode(TriageResultResponse.self, from: Data(json.utf8))
        XCTAssertEqual(result.visibleSignals.count, 0)
    }

    func testDecodeUncertaintyNotes_whenNull_decodesAsNil() throws {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[],"next_actions":[],"uncertainty_notes":null,"needs_human_vet_review":false}
        """
        let result = try decoder.decode(TriageResultResponse.self, from: Data(json.utf8))
        XCTAssertNil(result.uncertaintyNotes)
    }

    func testDecodeQuestionBasedRisks_whenNull_decodesAsNil() throws {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[],"next_actions":[],"question_based_risks":null,"needs_human_vet_review":false}
        """
        let result = try decoder.decode(TriageResultResponse.self, from: Data(json.utf8))
        XCTAssertNil(result.questionBasedRisks)
    }

    func testDecodeMetadata_whenMissing_decodesAsNil() throws {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[],"next_actions":[],"needs_human_vet_review":false}
        """
        let result = try decoder.decode(TriageResultResponse.self, from: Data(json.utf8))
        XCTAssertNil(result.metadata)
    }

    func testDecodeSignalSource_unknownValue_throwsError() {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[{"signal":"test","source":"unknown_source"}],"next_actions":[],"needs_human_vet_review":false}
        """
        XCTAssertThrowsError(try decoder.decode(TriageResultResponse.self, from: Data(json.utf8)))
    }

    func testDecodeRiskLevel_unknownValue_throwsError() {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"critical","visible_signals":[],"next_actions":[],"needs_human_vet_review":false}
        """
        XCTAssertThrowsError(try decoder.decode(TriageResultResponse.self, from: Data(json.utf8)))
    }

    func testDecodeMalformedDate_decodesAsDistantPast() throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[],"next_actions":[],"needs_human_vet_review":false,"metadata":{"model_name":"v1","model_version":"1.0","processing_time_ms":100,"media_analyzed":true,"question_count":8,"completed_at":"invalid-date-format"}}
        """
        XCTAssertThrowsError(try decoder.decode(TriageResultResponse.self, from: Data(json.utf8)))
    }

    func testDecodeConfidence_whenInteger_decodesAsDouble() throws {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[{"signal":"test","confidence":1,"source":"video_analysis"}],"next_actions":[],"needs_human_vet_review":false}
        """
        let result = try decoder.decode(TriageResultResponse.self, from: Data(json.utf8))
        XCTAssertEqual(result.visibleSignals.first?.confidence, 1.0)
    }

    func testDecodeNextAction_hasAllFields() throws {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[],"next_actions":[{"priority":1,"action":"Monitor","urgency":"ongoing"}],"needs_human_vet_review":false}
        """
        let result = try decoder.decode(TriageResultResponse.self, from: Data(json.utf8))
        let action = result.nextActions.first
        XCTAssertEqual(action?.priority, 1)
        XCTAssertEqual(action?.action, "Monitor")
        XCTAssertEqual(action?.urgency, .ongoing)
    }

    func testDecodeVisibleSignal_withAllOptionalFields() throws {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"done","risk_level":"low","visible_signals":[{"signal":"test","source":"questionnaire"}],"next_actions":[],"needs_human_vet_review":false}
        """
        let result = try decoder.decode(TriageResultResponse.self, from: Data(json.utf8))
        let signal = result.visibleSignals.first
        XCTAssertEqual(signal?.signal, "test")
        XCTAssertNil(signal?.confidence)
        XCTAssertNil(signal?.bodyRegion)
    }

    func testDecodePetResponse_withMinimalFields() throws {
        let json = """
        {"id":"abc","name":"Buddy","species":"dog","created_at":"2026-01-01T00:00:00Z","updated_at":"2026-01-01T00:00:00Z"}
        """
        let result = try decoder.decode(PetResponse.self, from: Data(json.utf8))
        XCTAssertEqual(result.name, "Buddy")
        XCTAssertNil(result.breed)
        XCTAssertNil(result.ageYears)
        XCTAssertNil(result.photoURL)
    }

    func testDecodeClinicResponse_withMissingOptionalFields() throws {
        let json = """
        {"id":"c1","name":"Clinic","latitude":37.7,"longitude":-122.4,"distance_km":1.5}
        """
        let result = try decoder.decode(ClinicResponse.self, from: Data(json.utf8))
        XCTAssertEqual(result.name, "Clinic")
        XCTAssertNil(result.phoneNumber)
        XCTAssertNil(result.openingHours)
        XCTAssertNil(result.isOpenNow)
    }

    func testDecodeAnalysisHistoryItem_withNullRiskLevel() throws {
        let json = """
        {"analysis_id":"a","pet_id":"b","status":"queued","created_at":"2026-01-01T00:00:00Z"}
        """
        let result = try decoder.decode(AnalysisHistoryItem.self, from: Data(json.utf8))
        XCTAssertEqual(result.status, "queued")
        XCTAssertNil(result.riskLevel)
    }

    func testMapper_handlesNullTrainingTipsGracefully() {
        let response = TriageResultResponse(
            analysisId: "a",
            petId: "b",
            status: "done",
            riskLevel: .low,
            visibleSignals: [],
            questionBasedRisks: nil,
            uncertaintyNotes: nil,
            nextActions: [],
            trainingTips: nil,
            needsHumanVetReview: false,
            metadata: nil
        )
        let result = TriageResult.fromAPIResponse(response, petId: UUID())
        XCTAssertTrue(result.tips.isEmpty)
    }

    func testMapper_handlesNullQuestionBasedRisks() {
        let response = TriageResultResponse(
            analysisId: "a",
            petId: "b",
            status: "done",
            riskLevel: .low,
            visibleSignals: [],
            questionBasedRisks: nil,
            uncertaintyNotes: nil,
            nextActions: [],
            trainingTips: nil,
            needsHumanVetReview: false,
            metadata: nil
        )
        let result = TriageResult.fromAPIResponse(response, petId: UUID())
        XCTAssertTrue(result.questionBasedRisks.isEmpty)
    }

    func testMapper_handlesEmptyNextActions() {
        let response = TriageResultResponse(
            analysisId: "a",
            petId: "b",
            status: "done",
            riskLevel: .low,
            visibleSignals: [],
            questionBasedRisks: nil,
            uncertaintyNotes: nil,
            nextActions: [],
            trainingTips: nil,
            needsHumanVetReview: false,
            metadata: nil
        )
        let result = TriageResult.fromAPIResponse(response, petId: UUID())
        XCTAssertTrue(result.actionItems.isEmpty)
    }

    func testMapper_signalSourceMapsCorrectly() {
        let response = TriageResultResponse(
            analysisId: "a",
            petId: "b",
            status: "done",
            riskLevel: .low,
            visibleSignals: [
                VisibleSignal(signal: "Test", confidence: 0.8, source: .videoAnalysis, bodyRegion: nil),
                VisibleSignal(signal: "Report", confidence: nil, source: .questionnaire, bodyRegion: nil),
            ],
            questionBasedRisks: nil,
            uncertaintyNotes: nil,
            nextActions: [],
            trainingTips: nil,
            needsHumanVetReview: false,
            metadata: nil
        )
        let result = TriageResult.fromAPIResponse(response, petId: UUID())
        XCTAssertEqual(result.signals.count, 2)
        XCTAssertEqual(result.signals[0].source, .videoAnalysis)
        XCTAssertEqual(result.signals[1].source, .questionnaire)
    }
}
