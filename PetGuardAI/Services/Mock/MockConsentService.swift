import Foundation

actor MockConsentService: ConsentServiceProtocol {
    private let simulatedDelay: UInt64 = 300_000_000

    func saveConsentEvent(_ request: CreateConsentEventRequest) async throws -> CreateConsentEventResponse {
        try await Task.sleep(nanoseconds: simulatedDelay)
        return CreateConsentEventResponse(
            consentEventId: UUID().uuidString,
            eventType: request.eventType.rawValue,
            scope: request.scope,
            recordedAt: Date()
        )
    }
}
