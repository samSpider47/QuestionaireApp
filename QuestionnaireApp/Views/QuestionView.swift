import SwiftUI

struct QuestionView: View {
    @ObservedObject var viewModel: QuizViewModel

    var body: some View {
        VStack {
            // Orange header
            Rectangle()
                .fill(Color(hex: "#FF7043"))
                .frame(height: 80)

            // Card container
            VStack(spacing: 12) {
                // Top row: left timer bubble and centered title
                HStack {
                    // Timer bubble (prestart / interval / question)
                    Text(bubbleText)
                        .font(.caption)
                        .foregroundColor(.white)
                        .frame(minWidth:50,minHeight: 30)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 8)
                        .background(Color.black)
                        .cornerRadius(8)
                        .padding([.top, .leading], -15)

                    Spacer()

                    Text("FLAGS CHALLENGE")
                        .font(.headline)
                        .fontWeight(.heavy)
                        .foregroundColor(Color(hex: "#FF7043"))
                        .shadow(color: Color.black.opacity(0.5), radius: 1, x: 0, y: 1)

                    Spacer()
                }
                .padding(.top, 6)

                // Question number bubble + question text
                HStack(alignment: .center, spacing: 10) {
                    Circle()
                        .fill(Color(hex: "#FF7043"))
                        .frame(width: 28, height: 28)
                        .overlay(
                            Text("\(viewModel.currentQuestionIndex + 1)")
                                .font(.caption2)
                                .foregroundColor(.white)
                        )
                        .padding(.leading, 6)

                    Text("GUESS THE COUNTRY FROM THE FLAG ?")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.black)
                        .multilineTextAlignment(.leading)
                    
                    Spacer()
                }
                .padding(.horizontal, 8)

                // Flag image + options
                if let q = viewModel.currentQuestion {
                    GeometryReader { geo in
                        HStack(spacing: 15) {
                            // Flag takes ~30% of available width
                            URLImageView(url: flagURL(for: q.country_code))
                                .frame(width: 70, height: 70)
                                .cornerRadius(5)
                                .padding(.leading, 8)

                            // Options grid takes ~70% of available width
                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), spacing: 15),
                                    GridItem(.flexible(), spacing: 15)
                                ],
                                spacing: 15
                            ) {
                                ForEach(Array(q.countries.enumerated()), id: \.offset) { _, country in
                                    OptionButton(country: country, viewModel: viewModel)
                                }
                            }
                            .frame(width: geo.size.width * 0.7) // ensures grid has fixed width
                            .padding(.trailing, 8)
                        }
                        .padding(.vertical, 6)
                    }
                    .frame(height: 140) // fixes row height so flag & options align nicely
                } else {
                    Text("No question available")
                        .padding()
                }

            } // card VStack
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
            .shadow(color: Color.gray.opacity(0.45), radius: 4, x: 0, y: 2)
            .padding()
        }
        Spacer()
    }

    // bubble text: prestart if active, else interval or question timer
    private var bubbleText: String {
        if viewModel.isPreStartCountdownActive {
            return viewModel.preStartCountdownString
        } else if viewModel.isIntervalActive {
            return formatTime(viewModel.intervalTimerRemaining)
        } else {
            return formatTime(viewModel.questionTimerRemaining)
        }
    }

    private func formatTime(_ seconds: Int) -> String {
        String(format: "%02d:%02d", max(0, seconds / 60), max(0, seconds % 60))
    }

    // helper to build flag URL
    private func flagURL(for code: String) -> URL? {
        let lower = code.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !lower.isEmpty else { return nil }
        return URL(string: "https://flagcdn.com/w320/\(lower).png")
    }
}

struct OptionButton: View {
    let country: Country
    @ObservedObject var viewModel: QuizViewModel

    var body: some View {
        Button(action: {
            viewModel.selectCountry(countryId: country.id)
        }) {
            VStack(spacing: 6) {
                Text(country.country_name)
                    .font(.subheadline)
                    .foregroundColor(Color.black)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(1)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, minHeight: 30)
                    .background(viewModel.optionBackground(for: country.id))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(viewModel.optionBorderColor(for: country.id), lineWidth: 1)
                    )

                let label = viewModel.optionFeedbackText(for: country.id)
                if !label.isEmpty {
                    Text(label.uppercased())
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundColor(label.lowercased() == "correct" ? .green : .orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.white)
                        .cornerRadius(4)
                } else {
                    Spacer().frame(height: 14)
                }
            }
        }
        .disabled(viewModel.isOptionDisabled)
    }
}

