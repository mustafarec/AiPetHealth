import SwiftUI

struct PetDetailView: View {
    @State var pet: Pet
    @State private var showEditSheet = false
    var onUpdate: ((Pet) -> Void)?

    var body: some View {
        List {
            Section {
                HStack {
                    Spacer()
                    Group {
                        if let data = pet.photoData, let uiImage = UIImage(data: data) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                        } else {
                            Image(systemName: pet.species == .dog ? "dog" : "cat")
                                .font(.system(size: 48))
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(width: 120, height: 120)
                    .clipShape(Circle())
                    .background(Circle().fill(Color(.systemGray5)))
                    Spacer()
                }
                .padding(.vertical, 8)
            }

            Section {
                LabeledContent("Name", value: pet.name)
                LabeledContent("Species", value: pet.species.displayName)
                if !pet.breed.isEmpty {
                    LabeledContent("Breed", value: pet.breed)
                }
                LabeledContent("Age", value: "\(pet.age) years")
                LabeledContent("Weight", value: String(format: "%.1f kg", pet.weightInKg))
            } header: {
                Text("Details")
            }

            if !pet.notes.isEmpty {
                Section {
                    Text(pet.notes)
                        .font(.subheadline)
                } header: {
                    Text("Notes")
                }
            }

            Section {
                LabeledContent("Added on") {
                    Text(pet.createdAt, style: .date)
                }
            }
        }
        .navigationTitle(pet.name)
        .toolbar {
            Button("Edit") {
                showEditSheet = true
            }
        }
        .sheet(isPresented: $showEditSheet) {
            AddEditPetView(
                onSave: { updatedPet in
                    pet = updatedPet
                    onUpdate?(updatedPet)
                },
                existingPet: pet
            )
        }
    }
}
