import SwiftUI

struct SymptomQuestionnaireView: View {
    @ObservedObject var viewModel: AnalyzeViewModel

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("Tell us what you've noticed")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .padding(.top, 16)

                    Text("Select the option that best describes each observation. This information helps provide a more accurate triage.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    ForEach(Array(viewModel.questions.enumerated()), id: \.element.id) { index, question in
                        QuestionCard(
                            question: question,
                            index: index,
                            selectedIndex: Binding(
                                get: { question.selectedOptionIndex },
                                set: { newValue in
                                    viewModel.answerQuestion(at: index, optionIndex: newValue ?? 0)
                                }
                            )
                        )
                    }
                }
                .padding(.horizontal)
            }

            VStack(spacing: 8) {
                HStack {
                    Text("\(viewModel.questions.filter { $0.selectedOptionIndex != nil }.count) of \(viewModel.questions.count) answered")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }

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
                        viewModel.goToNextStep()
                    } label: {
                        Text("Submit")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(viewModel.allQuestionsAnswered ? Color.accentColor : Color(.systemGray4))
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(!viewModel.allQuestionsAnswered)
                }
            }
            .padding()
            .background(
                Rectangle()
                    .fill(.regularMaterial)
                    .ignoresSafeArea(edges: .bottom)
            )
        }
        .navigationTitle("Symptoms")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct QuestionCard: View {
    let question: SymptomQuestion
    let index: Int
    @Binding var selectedIndex: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 8) {
                Text("\(index + 1).")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.accentColor)
                Text(question.text)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }

            ForEach(Array(question.options.enumerated()), id: \.offset) { optionIndex, option in
                Button {
                    selectedIndex = optionIndex
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: selectedIndex == optionIndex ? "record.circle.fill" : "circle")
                            .foregroundColor(selectedIndex == optionIndex ? .accentColor : .secondary)

                        Text(option)
                            .font(.subheadline)
                            .foregroundColor(.primary)

                        Spacer()
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color(.tertiarySystemGroupedBackground))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(
                                selectedIndex == optionIndex ? Color.accentColor : Color.clear,
                                lineWidth: 1
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
