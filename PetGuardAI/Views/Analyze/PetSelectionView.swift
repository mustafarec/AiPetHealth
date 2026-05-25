import SwiftUI

struct PetSelectionView: View {
    @ObservedObject var viewModel: AnalyzeViewModel

    var body: some View {
        VStack(spacing: 24) {
            Text("Which pet is this for?")
                .font(.title2)
                .fontWeight(.semibold)
                .padding(.top, 32)

            VStack(spacing: 12) {
                ForEach(viewModel.pets) { pet in
                    Button {
                        viewModel.selectPet(pet)
                    } label: {
                        HStack(spacing: 16) {
                            Group {
                                if let data = pet.photoData, let uiImage = UIImage(data: data) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    Image(systemName: pet.species == .dog ? "dog" : "cat")
                                        .font(.title2)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .frame(width: 52, height: 52)
                            .clipShape(Circle())
                            .background(Circle().fill(Color(.systemGray5)))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(pet.name)
                                    .font(.headline)
                                Text("\(pet.breed), \(pet.age) yrs")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            if viewModel.selectedPet?.id == pet.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.accentColor)
                                    .font(.title3)
                            }
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(.secondarySystemGroupedBackground))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(
                                            viewModel.selectedPet?.id == pet.id ? Color.accentColor : Color.clear,
                                            lineWidth: 2
                                        )
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)

            Spacer()

            Button {
                viewModel.goToNextStep()
            } label: {
                Text("Continue")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(viewModel.canProceedFromPetSelection ? Color.accentColor : Color(.systemGray4))
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(!viewModel.canProceedFromPetSelection)
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
        .navigationTitle("Analyze")
        .navigationBarTitleDisplayMode(.inline)
    }
}
