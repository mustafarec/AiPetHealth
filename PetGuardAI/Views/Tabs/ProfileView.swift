import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var subscriptionState: SubscriptionState
    @StateObject private var viewModel = ProfileViewModel()
    @State private var showSettings = false
    @State private var showAddPet = false

    var body: some View {
        NavigationStack {
            List {
                profileSection
                subscriptionSection
                petsSection
                generalSection
            }
            .navigationTitle("Profile")
            .sheet(isPresented: $showAddPet) {
                AddEditPetView { pet in
                    viewModel.addPet(pet)
                    showAddPet = false
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
        .task {
            viewModel.injectSubscriptionState(subscriptionState)
        }
    }

    private var profileSection: some View {
        Section {
            HStack(spacing: 16) {
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 48))
                    .foregroundColor(.accentColor)

                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.userProfile.displayName)
                        .font(.title3)
                        .fontWeight(.semibold)
                    Text(viewModel.userProfile.email)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 8)
        }
    }

    private var subscriptionSection: some View {
        Section {
            if subscriptionState.isSubscribed {
                premiumStatusRow
            } else {
                freeStatusRow
            }

            if subscriptionState.isSubscribed {
                Button {
                    if let url = URL(string: "itms-apps://apps.apple.com/account/subscriptions") {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Label("Manage Subscription", systemImage: "creditcard")
                }
            }
        } header: {
            Text("Plan")
        } footer: {
            if !subscriptionState.isSubscribed {
                Text("Upgrade to Premium for unlimited AI analyses, full history access, and personalized training plans.")
            }
        }
    }

    private var premiumStatusRow: some View {
        HStack {
            Label {
                Text(subscriptionState.currentTier == .lifetime ? "Lifetime" : "Premium")
                    .fontWeight(.medium)
            } icon: {
                Image(systemName: "crown.fill")
                    .foregroundColor(.yellow)
            }
            Spacer()
            Text("Active")
                .font(.caption)
                .foregroundColor(.green)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(Color.green.opacity(0.12)))
        }
    }

    private var freeStatusRow: some View {
        VStack(spacing: 10) {
            HStack {
                Label {
                    Text("Free Plan")
                        .fontWeight(.medium)
                } icon: {
                    Image(systemName: "crown")
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text("\(subscriptionState.freeAnalysesRemaining)/\(subscriptionState.freeAnalysesTotal) left")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Button {
                subscriptionState.showPaywall = true
            } label: {
                Text("Upgrade to Premium")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.accentColor)
                    )
                    .foregroundColor(.white)
            }
            .buttonStyle(.plain)
        }
    }

    private var petsSection: some View {
        Section {
            ForEach(viewModel.pets) { pet in
                NavigationLink {
                    PetDetailView(pet: pet) { updatedPet in
                        viewModel.updatePet(updatedPet)
                    }
                } label: {
                    HStack {
                        Image(systemName: pet.species == .dog ? "dog" : "cat")
                            .frame(width: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pet.name)
                                .font(.body)
                            Text("\(pet.breed) · \(pet.age) yrs · \(String(format: "%.1f", pet.weightInKg)) kg")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .onDelete { indexSet in
                viewModel.removePet(at: indexSet)
            }

            Button {
                showAddPet = true
            } label: {
                Label("Add Pet", systemImage: "plus")
            }
        } header: {
            Text("Your Pets")
        }
    }

    private var generalSection: some View {
        Section {
            Button {
                showSettings = true
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
        } header: {
            Text("General")
        }
    }
}
