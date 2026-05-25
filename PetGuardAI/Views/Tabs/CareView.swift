import SwiftUI
import MapKit

struct CareView: View {
    @StateObject private var viewModel = CareViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    emergencyBanner
                    mapSection
                    clinicListSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Care")
            .onAppear {
                viewModel.fetchNearbyClinics()
            }
            .refreshable {
                viewModel.fetchNearbyClinics()
            }
        }
    }

    private var emergencyBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "cross.case.fill")
                .font(.title2)
                .foregroundColor(.white)
            VStack(alignment: .leading, spacing: 4) {
                Text("Pet Emergency?")
                    .font(.headline)
                    .foregroundColor(.white)
                Text("Find the nearest emergency clinic now")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.9))
            }
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundColor(.white)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.red)
        )
    }

    private var mapSection: some View {
        Map(coordinateRegion: $viewModel.region, annotationItems: viewModel.clinics) { clinic in
            MapAnnotation(coordinate: clinic.coordinate) {
                VStack(spacing: 0) {
                    Image(systemName: "cross.case.fill")
                        .font(.title3)
                        .foregroundColor(.red)
                        .padding(6)
                        .background(Circle().fill(Color.white))
                        .shadow(radius: 2)
                }
            }
        }
        .frame(height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var clinicListSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Nearby Clinics")
                .font(.headline)

            if viewModel.isLoading {
                ProgressView("Finding clinics...")
                    .frame(maxWidth: .infinity)
                    .padding()
            } else if let error = viewModel.errorMessage {
                VStack(spacing: 8) {
                    Text("Unable to load clinics")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Button("Try Again") {
                        viewModel.fetchNearbyClinics()
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
                .frame(maxWidth: .infinity)
            } else {
                ForEach(viewModel.clinics) { clinic in
                    ClinicCard(
                        clinic: clinic,
                        onCall: { viewModel.callClinic(clinic) },
                        onDirections: { viewModel.openInMaps(clinic) }
                    )
                }
            }
        }
    }
}
