import SwiftUI
import PhotosUI
import AVKit

struct MediaCaptureView: View {
    @ObservedObject var viewModel: AnalyzeViewModel
    @State private var selectedItem: PhotosPickerItem?

    var body: some View {
        VStack(spacing: 24) {
            Text("Capture a Photo or Video")
                .font(.title2)
                .fontWeight(.semibold)
                .padding(.top, 32)

            Text("This helps the AI better understand your pet's condition. Media is only used for this analysis.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.systemGray5))
                    .aspectRatio(4/3, contentMode: .fit)

                if let data = viewModel.selectedMediaData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .aspectRatio(4/3, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "camera.viewfinder")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("Tap to select a photo or video")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal)

            HStack(spacing: 16) {
                PhotosPicker(selection: $selectedItem, matching: .images) {
                    Label("Choose Photo", systemImage: "photo.on.rectangle")
                        .font(.subheadline)
                }
                .buttonStyle(.bordered)

                if let data = viewModel.selectedMediaData {
                    Button(role: .destructive) {
                        viewModel.selectedMediaData = nil
                        viewModel.selectedMediaType = nil
                        selectedItem = nil
                    } label: {
                        Label("Remove", systemImage: "trash")
                            .font(.subheadline)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.horizontal)

            Spacer()

            HStack(spacing: 16) {
                Button {
                    viewModel.goBack()
                } label: {
                    Text("Back")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.systemGray5))
                        .foregroundColor(.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Button {
                    viewModel.startTriageIfConsented()
                } label: {
                    Text(viewModel.selectedMediaData != nil ? "Continue" : "Skip Media")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
        .navigationTitle("Analyze")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: selectedItem) { _, newItem in
            guard let item = newItem else { return }
            viewModel.loadMedia(from: item)
        }
    }
}
