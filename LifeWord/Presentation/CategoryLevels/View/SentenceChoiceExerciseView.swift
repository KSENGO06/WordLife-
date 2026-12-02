import SwiftUI

struct SentenceChoiceSectionView: View {
    @State private var queue: [SentenceChoiceExercise]
    private let totalCount: Int
    let audioPlayer: AudioPlayer
    let onComplete: () -> Void
    let onExit: ([String]) -> Void
    /// Викликається одразу після КОЖНОЇ відповіді — щоб прогрес зберігався
    /// миттєво, а не лише при явному виході (інакше він губиться, якщо
    /// застосунок завершиться системою на екрані "Закінчились серця").
    var onProgress: ([String]) -> Void = { _ in }

    @State private var didFinishOrExit = false
    @State private var showHeartsLimitSheet = false
    /// Номер спроби, що зростає з кожним handleAnswer() — щоб .id() нижче
    /// завжди змінювався і SwiftUI скидав стан вправи, навіть коли та сама
    /// (остання) вправа повертається в чергу після неправильної відповіді.
    @State private var attemptToken = 0

    init(exercises: [SentenceChoiceExercise], resumingIds: [String]? = nil, audioPlayer: AudioPlayer, onComplete: @escaping () -> Void, onExit: @escaping ([String]) -> Void, onProgress: @escaping ([String]) -> Void = { _ in }) {
        self.totalCount = exercises.count
        if let resumingIds {
            let byId = Dictionary(uniqueKeysWithValues: exercises.map { ($0.id, $0) })
            _queue = State(initialValue: resumingIds.compactMap { byId[$0] })
        } else {
            _queue = State(initialValue: exercises.shuffled())
        }
        self.audioPlayer = audioPlayer
        self.onComplete = onComplete
        self.onExit = onExit
        self.onProgress = onProgress
    }

    private var progress: Double {
        guard totalCount > 0 else { return 0 }
        return Double(totalCount - queue.count) / Double(totalCount)
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button { exit() } label: { Image(systemName: "xmark") }
                ProgressView(value: progress)
                HStack(spacing: 4) {
                    Image(systemName: "heart.fill").foregroundStyle(.red)
                    Text(HeartsManager.shared.isUnlimited ? "∞" : "\(HeartsManager.shared.hearts)").font(AppFont.interBold(17)).lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            .padding(.horizontal, 20)

            if let exercise = queue.first {
                SentenceChoiceExerciseView(exercise: exercise, audioPlayer: audioPlayer) { isCorrect in
                    handleAnswer(isCorrect)
                }
                .id("\(exercise.id)_\(attemptToken)")
            }
        }
        .padding(.top, 24)
        .onDisappear { exit() }
        .sheet(isPresented: $showHeartsLimitSheet, onDismiss: { exit() }) {
            LimitReachedSheetView(kind: .hearts)
        }
    }

    private func handleAnswer(_ isCorrect: Bool) {
        guard !queue.isEmpty else { return }
        attemptToken += 1
        let exercise = queue.removeFirst()
        if !isCorrect {
            HeartsManager.shared.loseHeart()
            // Як і в інших вправах (слова, речення) — неправильну відповідь
            // повертаємо в кінець черги, щоб користувач повторив її пізніше,
            // а не просто "втрачав" цю помилку назавжди.
            queue.append(exercise)
        }
        onProgress(queue.map { $0.id })
        if queue.isEmpty {
            finish()
        } else if !HeartsManager.shared.canPractice {
            showHeartsLimitSheet = true
        }
    }

    private func finish() {
        guard !didFinishOrExit else { return }
        didFinishOrExit = true
        onComplete()
    }
    private func exit() {
        guard !didFinishOrExit else { return }
        didFinishOrExit = true
        onExit(queue.map { $0.id })
    }
}
