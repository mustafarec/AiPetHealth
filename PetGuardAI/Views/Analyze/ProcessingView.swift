import SwiftUI

struct ProcessingView: View {
    @ObservedObject var viewModel: AnalyzeViewModel
    @State private var animationPhase: Double = 0

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                Circle()
                    .stroke(Color(.systemGray4), lineWidth: 8)
                    .frame(width: 120, height: 120)

                Circle()
                    .trim(from: 0, to: 0.7)
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: [.accentColor, .purple, .accentColor]),
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(animationPhase))

                Image(systemName: "stethoscope")
                    .font(.system(size: 36))
                    .foregroundColor(.accentColor)
            }

            VStack(spacing: 8) {
                Text("Analyzing...")
                    .font(.title3)
                    .fontWeight(.semibold)

                Text("Our AI is reviewing your pet's information.\nThis usually takes about 15–30 seconds.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Text("This does not replace veterinary care.")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 32)

            Spacer()

            if let error = viewModel.errorMessage {
                VStack(spacing: 12) {
                    Text("Something went wrong")
                        .font(.headline)
                    Text(error)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Try Again") {
                        viewModel.submitTriage()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
        }
        .navigationTitle("Analyze")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                animationPhase = 360
            }
        }
    }
}
