import Foundation

protocol ConsentServiceProtocol: Sendable {
    func saveConsentEvent(_ request: CreateConsentEventRequest) async throws -> CreateConsentEventResponse
}
