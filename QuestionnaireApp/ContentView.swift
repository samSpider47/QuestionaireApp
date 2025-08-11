
import SwiftUI
import CoreData


struct ContentView: View {
    private let context = PersistenceController.shared.container.viewContext
    @StateObject private var viewModel: QuizViewModel

    @Environment(\.scenePhase) private var scenePhase
    @State private var scheduledDate: Date = Date().addingTimeInterval(60)

    init() {
        let vm = QuizViewModel(context: PersistenceController.shared.container.viewContext)
        _viewModel = StateObject(wrappedValue: vm)
    }

    var body: some View {
        NavigationView {
            VStack {
                if viewModel.isLoading {
                    Spacer()
                    ProgressView("Loading...")
                    Spacer()
                } else {
                    if viewModel.quizCompleted {
                        QuizCompleteView(score: viewModel.score, totalQuestions: viewModel.totalQuestions) {
                            viewModel.clearAllSavedState()
                        }
                    } else if viewModel.scheduledStartTime == nil && !viewModel.isQuizStarted {
                        ScheduleView(scheduledDate: $scheduledDate) {
                            viewModel.scheduleChallenge(at: scheduledDate)
                        }
                    } else if viewModel.isPreStartCountdownActive {
                        PreStartCountdownView(countdownString: viewModel.preStartCountdownString)
                    } else if viewModel.isQuizStarted {
                        if !viewModel.questions.isEmpty {
                            QuestionView(viewModel: viewModel)
                                .id(viewModel.questions[viewModel.currentQuestionIndex].id)
                        } else {
                            Text("No questions available")
                        }
                    } else {
                        Text("Waiting for scheduled start time...")
                    }
                }

            }
            .onAppear {
                viewModel.loadGameState()
                viewModel.restoreScheduledStartIfNeeded()
            }
            .onChange(of: scenePhase) { newPhase in
                switch newPhase {
                case .background:
                    viewModel.saveGameState()
                case .active:
                    viewModel.loadGameState()
                default:
                    break
                }
            }
            .navigationBarHidden(true)
        }
    }
}






