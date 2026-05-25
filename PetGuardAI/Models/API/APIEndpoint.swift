import Foundation

enum APIEndpoint {
    case createUploadURL(petId: UUID)
    case createAnalysis(petId: UUID)
    case pollAnalysis(analysisId: String)
    case fetchResult(analysisId: String)
    case listPets
    case createPet
    case updatePet(petId: String)
    case deletePet(petId: String)
    case listAnalysisHistory
    case listClinics
    case saveConsentEvent

    var path: String {
        switch self {
        case .createUploadURL(let petId):
            return "/v1/pets/\(petId.uuidString)/media/upload-url"
        case .createAnalysis(let petId):
            return "/v1/pets/\(petId.uuidString)/analyses"
        case .pollAnalysis(let analysisId):
            return "/v1/analyses/\(analysisId)"
        case .fetchResult(let analysisId):
            return "/v1/analyses/\(analysisId)/result"
        case .listPets:
            return "/v1/pets"
        case .createPet:
            return "/v1/pets"
        case .updatePet(let petId):
            return "/v1/pets/\(petId)"
        case .deletePet(let petId):
            return "/v1/pets/\(petId)"
        case .listAnalysisHistory:
            return "/v1/analyses"
        case .listClinics:
            return "/v1/clinics"
        case .saveConsentEvent:
            return "/v1/consent-events"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .createUploadURL: return .post
        case .createAnalysis: return .post
        case .pollAnalysis: return .get
        case .fetchResult: return .get
        case .listPets: return .get
        case .createPet: return .post
        case .updatePet: return .put
        case .deletePet: return .delete
        case .listAnalysisHistory: return .get
        case .listClinics: return .get
        case .saveConsentEvent: return .post
        }
    }

    var requiresAuth: Bool {
        true
    }

    var requiresConsent: Bool {
        switch self {
        case .createUploadURL, .createAnalysis:
            return true
        default:
            return false
        }
    }
}
