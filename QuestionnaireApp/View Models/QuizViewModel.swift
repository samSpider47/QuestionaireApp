import Combine
import SwiftUI
import CoreData
import Foundation



final class QuizViewModel: ObservableObject {
    // MARK: - Data
    @Published var questions: [Question] = []
    @Published var isLoading: Bool = true

    // MARK: - Game state
    @Published var currentQuestionIndex: Int = 0
    @Published var score: Int = 0
    @Published var quizCompleted: Bool = false

    // UI state
    @Published var selectedCountryId: Int? = nil
    @Published var isOptionDisabled: Bool = false
    @Published var feedbackShown: Bool = false

    // Scheduling & phases
    @Published var scheduledStartTime: Date? = nil
    @Published var isPreStartCountdownActive: Bool = false
    @Published var preStartCountdownString: String = "00:20"
    @Published var isQuizStarted: Bool = false

    // Timers
    @Published var questionTimerRemaining: Int = 30
    @Published var isIntervalActive: Bool = false
    @Published var intervalTimerRemaining: Int = 10

    // small flag used during restore to avoid double-start
    @Published var hasRestoredQuiz: Bool = false

    // Core Data
    private let context: NSManagedObjectContext
    private var savedQuizState: QuizState? = nil

    // Timer control (reused for pre-start, question, interval)
    private var timer: Timer?

    // Constants
    private let questionDuration = 30
    private let intervalDuration = 10
    private let preStartDuration = 20 // last N seconds before scheduled start to show "CHALLENGE WILL START IN 00:20"

    // persistence key for scheduled start (keeps model simpler)
    private let scheduledKey = "FlagsChallenge.scheduledStartTime"

    init(context: NSManagedObjectContext) {
        self.context = context
        loadQuestions()
        loadGameState()
        restoreScheduledStartIfNeeded()
    }

    // MARK: - Helpers
    var totalQuestions: Int { questions.count }
    var currentQuestion: Question? {
        guard questions.indices.contains(currentQuestionIndex) else { return nil }
        return questions[currentQuestionIndex]
    }

    // MARK: - Load questions
    func loadQuestions() {
        isLoading = true
        DispatchQueue.global(qos: .background).async {
            var loaded: [Question] = []
            if let url = Bundle.main.url(forResource: "questions", withExtension: "json") {
                do {
                    let data = try Data(contentsOf: url)
                    let decoded = try JSONDecoder().decode(QuestionList.self, from: data)
                    loaded = decoded.questions
                } catch {
                    print("❌ JSON decode error:", error)
                }
            } else {
                print("❌ questions.json not found in bundle")
            }

            DispatchQueue.main.async {
                self.questions = loaded
                if self.savedQuizState == nil {
                    self.currentQuestionIndex = 0
                    self.score = 0
                    self.quizCompleted = loaded.isEmpty
                }
                self.isLoading = false
            }
        }
    }

    // MARK: - Scheduling (pre-start)
    /// Schedule the challenge for a specific absolute Date.
    /// The pre-start *20s* countdown will only begin when the time left <= preStartDuration.
    func scheduleChallenge(at date: Date) {
        scheduledStartTime = date
        // persist scheduled start time (survives kill/relaunch)
        UserDefaults.standard.set(date.timeIntervalSince1970, forKey: scheduledKey)
        isQuizStarted = false
        isPreStartCountdownActive = false
        preStartCountdownString = formatTime(preStartDuration) // default display for final countdown
        // start monitoring (timer will decide waiting vs pre-start phase)
        timer?.invalidate()
        startPreStartMonitor()
    }

    /// Starts a monitor timer which:
    ///  - waits while (time until start) > preStartDuration
    ///  - when time until start <= preStartDuration it flips to pre-start countdown
    ///  - when time reaches 0 it starts the quiz
    private func startPreStartMonitor() {
        timer?.invalidate()
        guard let scheduled = scheduledStartTime else { return }

        // run every second and compute remaining from system clock (prevents drift)
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            guard let target = self.scheduledStartTime else {
                self.timer?.invalidate()
                return
            }

            let now = Date()
            let totalRemaining = Int(target.timeIntervalSince(now)) // seconds until scheduled start

            if totalRemaining <= 0 {
                // scheduled start reached -> begin quiz
                self.timer?.invalidate()
                self.isPreStartCountdownActive = false
                self.clearSavedScheduledStart()
                DispatchQueue.main.async {
                    self.isQuizStarted = true
                    self.startQuiz()
                }
                return
            }

            // If more than preStartDuration away -> still waiting (do not show 20s countdown)
            if totalRemaining > self.preStartDuration {
                // Waiting phase: show time until the pre-start window begins (optional)
                let waitUntilPrestart = totalRemaining - self.preStartDuration
                self.preStartCountdownString = self.formatTime(waitUntilPrestart)
                self.isPreStartCountdownActive = false
                return
            }

            // Now we are within the pre-start window (<= preStartDuration seconds left)
            // Show the 20s countdown (or less if scheduled time is less than preStartDuration)
            self.isPreStartCountdownActive = true
            let secondsInPrestart = max(0, totalRemaining) // 0..preStartDuration
            self.preStartCountdownString = self.formatTime(secondsInPrestart)
        }
    }

    // Remove persisted scheduled time
    private func clearSavedScheduledStart() {
        UserDefaults.standard.removeObject(forKey: scheduledKey)
        scheduledStartTime = nil
    }

    // Restore scheduled start from UserDefaults if present
     func restoreScheduledStartIfNeeded() {
        let ts = UserDefaults.standard.double(forKey: scheduledKey)
        if ts <= 0 { return }
        let saved = Date(timeIntervalSince1970: ts)
        scheduledStartTime = saved

        // If the saved scheduled start is already passed, don't restart waiting — let resume logic handle quiz.
        let now = Date()
        if now >= saved {
            if savedQuizState == nil || (savedQuizState?.questionStartDate == nil && !(savedQuizState?.isIntervalActive ?? false)) {
                DispatchQueue.main.async {
                    self.isQuizStarted = true
                    self.startQuiz()
                }
            }
            return
        }

        // scheduled start is in the future -> start monitor to watch until pre-start window
        startPreStartMonitor()
    }

    // MARK: - Start / restart quiz
    func startQuiz() {
        currentQuestionIndex = max(0, currentQuestionIndex)
        score = savedQuizState == nil ? 0 : score
        quizCompleted = false
        selectedCountryId = nil
        isOptionDisabled = false
        feedbackShown = false
        isIntervalActive = false

        // Begin question timer (or resume if saved)
        startQuestionTimer()
    }

    // MARK: - Question timer
    func startQuestionTimer(remaining: Int? = nil) {
        timer?.invalidate()

        questionTimerRemaining = remaining ?? questionDuration

        // persist a question start anchor so resume can compute remaining
        let elapsed = questionDuration - questionTimerRemaining
        let questionStart = Date().addingTimeInterval(-TimeInterval(elapsed))
        savedQuizState?.questionStartDate = questionStart
        savedQuizState?.intervalStartDate = nil
        saveGameState()

        isOptionDisabled = false
        feedbackShown = false
        selectedCountryId = nil

        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.questionTimerRemaining > 0 {
                self.questionTimerRemaining -= 1
                self.saveGameStateIfNeeded()
            } else {
                self.timer?.invalidate()
                self.handleQuestionTimerEnd()
            }
        }
    }

    func handleQuestionTimerEnd() {
        DispatchQueue.main.async {
            self.feedbackShown = true
            self.isOptionDisabled = true

            if self.selectedCountryId == nil {
                self.selectedCountryId = -1 // unanswered => treated as wrong
            }

            self.savedQuizState?.selectedCountryId = Int32(self.selectedCountryId ?? -1)
            self.savedQuizState?.score = Int16(self.score)
            self.savedQuizState?.quizCompleted = self.quizCompleted
            self.savedQuizState?.isIntervalActive = true
            self.savedQuizState?.intervalStartDate = Date()
            self.saveGameState()

            self.startIntervalTimer()
        }
    }

    // MARK: - Interval timer
    func startIntervalTimer(remaining: Int? = nil) {
        timer?.invalidate()
        isIntervalActive = true
        intervalTimerRemaining = remaining ?? intervalDuration

        let elapsed = intervalDuration - intervalTimerRemaining
        let intervalStart = Date().addingTimeInterval(-TimeInterval(elapsed))
        savedQuizState?.intervalStartDate = intervalStart
        savedQuizState?.questionStartDate = nil
        savedQuizState?.isIntervalActive = true
        saveGameState()

        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.intervalTimerRemaining > 0 {
                self.intervalTimerRemaining -= 1
                self.saveGameStateIfNeeded()
            } else {
                self.timer?.invalidate()
                self.handleIntervalTimerEnd()
            }
        }
    }

    func handleIntervalTimerEnd() {
        DispatchQueue.main.async {
            self.isIntervalActive = false
            self.savedQuizState?.isIntervalActive = false
            self.savedQuizState?.intervalStartDate = nil
            self.saveGameState()
            self.goToNextQuestion()
        }
    }

    // MARK: - Selection
    func selectCountry(countryId: Int) {
        guard !isOptionDisabled, let q = currentQuestion else { return }
        selectedCountryId = countryId
        isOptionDisabled = true
        if countryId == q.answer_id { score += 1 }
        feedbackShown = true
        savedQuizState?.selectedCountryId = Int32(countryId)
        savedQuizState?.score = Int16(score)
        saveGameState()
        timer?.invalidate()
        startIntervalTimer()
    }

    // MARK: - Navigation
    func goToNextQuestion() {
        selectedCountryId = nil
        isOptionDisabled = false
        feedbackShown = false
        isIntervalActive = false
        intervalTimerRemaining = intervalDuration

        if currentQuestionIndex + 1 < questions.count {
            currentQuestionIndex += 1
            savedQuizState?.currentQuestion = Int16(currentQuestionIndex)
            savedQuizState?.selectedCountryId = 0
            savedQuizState?.score = Int16(score)
            saveGameState()
            startQuestionTimer()
        } else {
            // Quiz completed
            quizCompleted = true
            savedQuizState?.quizCompleted = true
            saveGameState()

            // Clear all saved state so next launch is fresh
            clearAllSavedState()
        }
    }

    // MARK: - Clear saved state after quiz completion or restart
    func clearAllSavedState() {
        clearSavedScheduledStart()
        if let state = savedQuizState {
            context.delete(state)
            saveContext()
            savedQuizState = nil
        }
        isQuizStarted = false
    }

    // MARK: - Core Data state
    private let entityName = "QuizState"

    func loadGameState() {
        let req = NSFetchRequest<QuizState>(entityName: entityName)
        req.fetchLimit = 1
        do {
            let results = try context.fetch(req)
            if let state = results.first {
                savedQuizState = state
                currentQuestionIndex = Int(state.currentQuestion)
                score = Int(state.score)
                let sel = Int(state.selectedCountryId)
                selectedCountryId = (sel == 0 ? nil : (sel == -1 ? nil : sel))
                quizCompleted = state.quizCompleted
                isIntervalActive = state.isIntervalActive

                // resume timers using saved anchors
                resumeTimersAfterLoading(
                    questionStart: state.questionStartDate,
                    intervalStart: state.intervalStartDate,
                    isInterval: state.isIntervalActive
                )
            } else {
                createNewQuizState()
            }
        } catch {
            print("❌ Failed to fetch QuizState: \(error)")
            createNewQuizState()
        }
    }

    private func createNewQuizState() {
        let newState = QuizState(context: context)
        newState.id = UUID()
        newState.currentQuestion = 0
        newState.score = 0
        newState.selectedCountryId = 0
        newState.quizCompleted = false
        newState.isIntervalActive = false
        newState.questionStartDate = nil
        newState.intervalStartDate = nil
        savedQuizState = newState
        saveContext()
    }

    func saveGameState() {
        guard let state = savedQuizState else { return }
        state.currentQuestion = Int16(currentQuestionIndex)
        state.score = Int16(score)
        state.selectedCountryId = Int32(selectedCountryId ?? 0)
        state.quizCompleted = quizCompleted
        state.isIntervalActive = isIntervalActive
        do {
            try context.save()
        } catch {
            print("❌ Failed to save game state: \(error)")
        }
    }

    private func saveGameStateIfNeeded() {
        // You can implement throttling if needed
        saveGameState()
    }

    private func saveContext() {
        do {
            try context.save()
        } catch {
            print("❌ Core Data save error: \(error)")
        }
    }

    private func resumeTimersAfterLoading(
        questionStart: Date?,
        intervalStart: Date?,
        isInterval: Bool
    ) {
        timer?.invalidate()
        let now = Date()

        if isInterval, let intervalStart = intervalStart {
            let elapsed = Int(now.timeIntervalSince(intervalStart))
            let remaining = max(0, intervalDuration - elapsed)
            if remaining > 0 {
                startIntervalTimer(remaining: remaining)
            } else {
                handleIntervalTimerEnd()
            }
        } else if let questionStart = questionStart {
            let elapsed = Int(now.timeIntervalSince(questionStart))
            let remaining = max(0, questionDuration - elapsed)
            if remaining > 0 {
                startQuestionTimer(remaining: remaining)
            } else {
                handleQuestionTimerEnd()
            }
        } else {
            // No timer data — start fresh question timer
            startQuestionTimer()
        }
    }

    // MARK: - Formatting
    func formatTime(_ seconds: Int) -> String {
        String(format: "%02d:%02d", max(0, seconds / 60), max(0, seconds % 60))
    }
    
    
    // Background color for an option based on selection and correctness
    func optionBackground(for countryId: Int) -> Color {
        guard let q = currentQuestion else { return Color.clear }
        if !feedbackShown {
            // No feedback yet: highlight selected option lightly
            return countryId == selectedCountryId ? Color.gray.opacity(0.3) : Color.clear
        }

        // Feedback shown: green for correct, red for wrong selection, clear otherwise
        if countryId == q.answer_id {
            return Color.clear
           // return Color.green.opacity(0.3)
        } else if countryId == selectedCountryId {
          //  return Color.red.opacity(0.3)
            return Color(hex: "#FF7043")
        } else {
            return Color.clear
        }
    }

    // Border color for an option
    func optionBorderColor(for countryId: Int) -> Color {
        guard let q = currentQuestion else { return Color.clear }
        if !feedbackShown {
            // Highlight selected option border in black before feedback
            return countryId == selectedCountryId ? Color.black : Color.gray.opacity(0.5)
        }

        // Feedback shown: green border for correct answer, orange for wrong selected option
        if countryId == q.answer_id {
            return Color.green
        } else if countryId == selectedCountryId {
            return Color.orange
        } else {
            return Color.black.opacity(0.5)
        }
    }

    // Text label for feedback below option buttons
    func optionFeedbackText(for countryId: Int) -> String {
        guard let q = currentQuestion else { return "" }
        if !feedbackShown { return "" }

        if countryId == q.answer_id {
            return "Correct".uppercased()
        } else if countryId == selectedCountryId {
            return "Wrong".uppercased()
        } else {
            return ""
        }
    }

    
}

