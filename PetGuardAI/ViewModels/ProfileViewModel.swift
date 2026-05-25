import Foundation

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var userProfile: UserProfile = UserProfile.sample
    @Published var pets: [Pet] = [Pet.sampleDog, Pet.sampleCat]

    private var subscriptionState: SubscriptionState

    var currentTier: SubscriptionTier { subscriptionState.currentTier }
    var isSubscribed: Bool { subscriptionState.hasEntitlement(.premiumAnalysis) }

    init(subscriptionState: SubscriptionState) {
        self.subscriptionState = subscriptionState
    }

    convenience init() {
        self.init(subscriptionState: SubscriptionState(
            subscriptionService: MockSubscriptionService(isSubscribed: false, freeAnalyses: 3)
        ))
    }

    func injectSubscriptionState(_ state: SubscriptionState) {
        self.subscriptionState = state
    }

    var tierDisplayName: String {
        switch currentTier {
        case .free: return "Free"
        case .premium: return "Premium"
        case .lifetime: return "Lifetime"
        }
    }

    var freeAnalysesRemaining: Int { subscriptionState.freeAnalysesRemaining }
    var freeAnalysesTotal: Int { subscriptionState.freeAnalysesTotal }

    func showUpgrade() {
        subscriptionState.showPaywall = true
    }

    func updateProfile(name: String, email: String) {
        userProfile.displayName = name
        userProfile.email = email
    }

    func addPet(_ pet: Pet) {
        pets.append(pet)
    }

    func removePet(at indexSet: IndexSet) {
        pets.remove(atOffsets: indexSet)
    }

    func updatePet(_ pet: Pet) {
        guard let index = pets.firstIndex(where: { $0.id == pet.id }) else { return }
        pets[index] = pet
    }
}
