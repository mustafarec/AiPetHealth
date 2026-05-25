import Foundation

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var pets: [Pet] = [Pet.sampleDog, Pet.sampleCat]
    @Published var recentTriageResults: [TriageResult] = []
    @Published var isLoading: Bool = false

    var hasPets: Bool { !pets.isEmpty }
    var recentResultsCount: Int { recentTriageResults.count }
    var latestResult: TriageResult? { recentTriageResults.first }

    func addSampleTriage(_ result: TriageResult) {
        recentTriageResults.insert(result, at: 0)
    }
}
