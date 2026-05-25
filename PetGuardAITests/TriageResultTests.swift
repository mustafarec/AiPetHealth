import XCTest
@testable import PetGuardAI

final class TriageResultTests: XCTestCase {

    func makeResult(riskLevel: RiskLevel = .low) -> TriageResult {
        TriageResult(
            analysisId: "test-123",
            petId: UUID(),
            riskLevel: riskLevel,
            signals: [SignalDetail(signal: "Test signal", confidence: 0.9, source: .videoAnalysis, bodyRegion: nil)],
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Test note")],
            actionItems: [NextActionDetail(priority: 1, action: "Test action", urgency: .ongoing)],
            tips: [],
            needsHumanVetReview: false,
            metadata: nil
        )
    }

    func testTriageResult_isEmergencyCase_whenRiskLevelIsEmergency_returnsTrue() {
        let result = makeResult(riskLevel: .emergency)
        XCTAssertTrue(result.isEmergencyCase)
    }

    func testTriageResult_isEmergencyCase_whenRiskLevelIsLow_returnsFalse() {
        let result = makeResult(riskLevel: .low)
        XCTAssertFalse(result.isEmergencyCase)
    }

    func testTriageResult_hasTips_whenTipsNotEmpty_returnsTrue() {
        let result = TriageResult(
            analysisId: nil,
            petId: UUID(),
            riskLevel: .low,
            signals: [],
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Note")],
            actionItems: [NextActionDetail(priority: 1, action: "Action", urgency: .ongoing)],
            tips: [TrainingTipDetail(title: "Tip", description: "Desc", applicableSpecies: ["dog"], caution: nil)],
            needsHumanVetReview: false
        )
        XCTAssertTrue(result.hasTips)
    }

    func testTriageResult_hasTips_whenTipsEmpty_returnsFalse() {
        let result = makeResult()
        XCTAssertFalse(result.hasTips)
    }

    func testTriageResult_hasCategoryBreakdown_whenNotEmpty_returnsTrue() {
        let result = TriageResult(
            analysisId: nil,
            petId: UUID(),
            riskLevel: .low,
            signals: [],
            questionBasedRisks: [CategoryRisk(category: "mobility", riskLevel: .moderate, explanation: "Test")],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Note")],
            actionItems: [NextActionDetail(priority: 1, action: "Action", urgency: .ongoing)],
            needsHumanVetReview: false
        )
        XCTAssertTrue(result.hasCategoryBreakdown)
    }

    func testTriageResult_signalsFromAI_filtersBySource() {
        let result = TriageResult(
            analysisId: nil,
            petId: UUID(),
            riskLevel: .low,
            signals: [
                SignalDetail(signal: "AI found", confidence: 0.8, source: .videoAnalysis, bodyRegion: nil),
                SignalDetail(signal: "Reported", confidence: nil, source: .questionnaire, bodyRegion: nil),
            ],
            questionBasedRisks: [],
            uncertaintyNotes: [UncertaintyDetail(category: "overall", note: "Note")],
            actionItems: [NextActionDetail(priority: 1, action: "Action", urgency: .ongoing)],
            needsHumanVetReview: false
        )
        XCTAssertEqual(result.signalsFromAI.count, 1)
        XCTAssertEqual(result.signalsFromAI.first?.source, .videoAnalysis)
        XCTAssertEqual(result.signalsFromQuestionnaire.count, 1)
    }

    func testSignalDetail_confidenceText_formatsPercentage() {
        let signal = SignalDetail(signal: "Test", confidence: 0.87, source: .videoAnalysis, bodyRegion: nil)
        XCTAssertEqual(signal.confidenceText, "87% confidence")
    }

    func testSignalDetail_confidenceText_nilWhenNoConfidence() {
        let signal = SignalDetail(signal: "Test", confidence: nil, source: .questionnaire, bodyRegion: nil)
        XCTAssertNil(signal.confidenceText)
    }

    func testUrgencyLevel_displayText_isNotEmpty() {
        for urgency in [UrgencyLevel.immediate, .within2h, .within24h, .within48h, .ongoing] {
            XCTAssertFalse(urgency.displayText.isEmpty)
        }
    }

    func testRiskLevel_systemImageName_isNotEmpty() {
        for level in RiskLevel.allCases {
            XCTAssertFalse(level.systemImageName.isEmpty)
        }
    }

    func testRiskLevel_displayName_isNotEmpty() {
        for level in RiskLevel.allCases {
            XCTAssertFalse(level.displayName.isEmpty)
        }
    }

    func testRiskLevel_isEmergency_onlyTrueForEmergency() {
        XCTAssertFalse(RiskLevel.low.isEmergency)
        XCTAssertFalse(RiskLevel.moderate.isEmergency)
        XCTAssertFalse(RiskLevel.high.isEmergency)
        XCTAssertTrue(RiskLevel.emergency.isEmergency)
    }

    func testTriageResult_id_isUnique() {
        let result1 = makeResult()
        let result2 = makeResult()
        XCTAssertNotEqual(result1.id, result2.id)
    }

    func testUncertaintyDetail_isOverall_trueForOverall() {
        let detail = UncertaintyDetail(category: "overall", note: "Note")
        XCTAssertTrue(detail.isOverall)
    }

    func testUncertaintyDetail_isOverall_falseForOther() {
        let detail = UncertaintyDetail(category: "video_quality", note: "Note")
        XCTAssertFalse(detail.isOverall)
    }

    func testTrainingTipDetail_hasCaution_whenCautionPresent() {
        let tip = TrainingTipDetail(title: "T", description: "D", applicableSpecies: ["dog"], caution: "Be careful")
        XCTAssertTrue(tip.hasCaution)
    }

    func testTrainingTipDetail_hasCaution_whenNil() {
        let tip = TrainingTipDetail(title: "T", description: "D", applicableSpecies: ["dog"], caution: nil)
        XCTAssertFalse(tip.hasCaution)
    }

    func testAnalysisMetadata_processingTimeFormatted_seconds() {
        let meta = AnalysisMetadata(
            modelName: "test", modelVersion: "1.0", processingTimeMs: 3245,
            mediaAnalyzed: true, questionCount: 8, completedAt: Date()
        )
        XCTAssertEqual(meta.processingTimeFormatted, "3.2s")
    }

    func testAnalysisMetadata_processingTimeFormatted_milliseconds() {
        let meta = AnalysisMetadata(
            modelName: "test", modelVersion: "1.0", processingTimeMs: 450,
            mediaAnalyzed: true, questionCount: 8, completedAt: Date()
        )
        XCTAssertEqual(meta.processingTimeFormatted, "450ms")
    }
}
