import SwiftUI
import PhotosUI

struct AddEditPetView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name: String = ""
    @State private var species: Species = .dog
    @State private var breed: String = ""
    @State private var age: String = ""
    @State private var weight: String = ""
    @State private var notes: String = ""
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var photoData: Data?

    var onSave: ((Pet) -> Void)?
    var existingPet: Pet?

    init(onSave: ((Pet) -> Void)? = nil, existingPet: Pet? = nil) {
        self.onSave = onSave
        self.existingPet = existingPet
        if let pet = existingPet {
            _name = State(initialValue: pet.name)
            _species = State(initialValue: pet.species)
            _breed = State(initialValue: pet.breed)
            _age = State(initialValue: String(pet.age))
            _weight = State(initialValue: String(pet.weightInKg))
            _notes = State(initialValue: pet.notes)
            _photoData = State(initialValue: pet.photoData)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                photoSection
                detailsSection
                notesSection
            }
            .navigationTitle(existingPet != nil ? "Edit Pet" : "Add Pet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { savePet() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private var photoSection: some View {
        Section {
            HStack {
                Spacer()
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Group {
                        if let data = photoData, let uiImage = UIImage(data: data) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                        } else {
                            VStack(spacing: 8) {
                                Image(systemName: species == .dog ? "dog" : "cat")
                                    .font(.system(size: 32))
                                    .foregroundColor(.secondary)
                                Text("Add Photo")
                                    .font(.caption)
                                    .foregroundColor(.accentColor)
                            }
                        }
                    }
                    .frame(width: 100, height: 100)
                    .clipShape(Circle())
                    .background(Circle().fill(Color(.systemGray5)))
                }
                Spacer()
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self) {
                        photoData = data
                    }
                }
            }
        }
    }

    private var detailsSection: some View {
        Section {
            TextField("Name", text: $name)

            Picker("Species", selection: $species) {
                ForEach(Species.allCases) { species in
                    Text(species.displayName).tag(species)
                }
            }

            TextField("Breed", text: $breed)

            TextField("Age (years)", text: $age)
                .keyboardType(.numberPad)

            TextField("Weight (kg)", text: $weight)
                .keyboardType(.decimalPad)
        } header: {
            Text("Details")
        }
    }

    private var notesSection: some View {
        Section {
            TextEditor(text: $notes)
                .frame(minHeight: 80)
        } header: {
            Text("Notes")
        }
    }

    private func savePet() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let pet = Pet(
            id: existingPet?.id ?? UUID(),
            name: name,
            species: species,
            breed: breed,
            age: Int(age) ?? 0,
            weightInKg: Double(weight) ?? 0,
            photoData: photoData,
            notes: notes,
            createdAt: existingPet?.createdAt ?? Date()
        )
        onSave?(pet)
        dismiss()
    }
}
