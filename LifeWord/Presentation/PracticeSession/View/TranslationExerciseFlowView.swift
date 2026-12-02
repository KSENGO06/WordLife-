import SwiftUI

/// Проходить по всіх вправах "переклади речення" категорії одну за одною:
/// показує українське речення, а гравець складає англійський переклад
/// зі слів-плиток (правильні токени + кілька приманок з інших речень
/// категорії) — той самий механізм, що й у PuzzleExerciseView/SentenceBuilderView
/// для звичайних слів.
///
/// Чергою керує TranslationExerciseFlowViewModel (той самий підхід, що й у
/// LevelSectionView/SentenceChoiceExerciseView): неправильна відповідь
/// забирає серце й повертається в кінець черги, а при 0 сердець — показує
/// той самий ліміт-шит і виходить. Прогрес (resumingIds/onExit/onProgress)
/// теж зберігається так само, як в інших вправах категорії.
struct TranslationExerciseFlowView: View {
    @State private var viewModel: TranslationExerciseFlowViewModel
    @State private var didFinishOrExit = false
    @State private var showHeartsLimitSheet = false
    let categoryId: String
    let audioPlayer: AudioPlayer
    var onComplete: () -> Void = {}
    var onExit: ([String]) -> Void = { _ in }
    /// Викликається одразу після КОЖНОЇ відповіді — щоб прогрес зберігався
    /// миттєво, а не лише при явному виході (інакше губиться, якщо
    /// застосунок завершиться системою на екрані "Закінчились серця").
    var onProgress: ([String]) -> Void = { _ in }

    private let exercises: [TranslationExercise]

    init(exercises: [TranslationExercise], categoryId: String, resumingIds: [String]? = nil, audioPlayer: AudioPlayer, onComplete: @escaping () -> Void = {}, onExit: @escaping ([String]) -> Void = { _ in }, onProgress: @escaping ([String]) -> Void = { _ in }) {
        self.exercises = exercises
        _viewModel = State(wrappedValue: TranslationExerciseFlowViewModel(exercises: exercises, resumingIds: resumingIds))
        self.categoryId = categoryId
        self.audioPlayer = audioPlayer
        self.onComplete = onComplete
        self.onExit = onExit
        self.onProgress = onProgress
    }

    /// Пул усіх слів з answerTokens усіх вправ категорії — джерело приманок.
    private var allTokensPool: [String] {
        exercises.flatMap { $0.answerTokens }
    }

    private func decoys(for exercise: TranslationExercise) -> [String] {
        let correct = Set(exercise.answerTokens.map { $0.lowercased() })
        let pool = Array(Set(allTokensPool)).filter { !correct.contains($0.lowercased()) }
        return Array(pool.shuffled().prefix(4))
    }

    var body: some View {
        Group {
            if let exercise = viewModel.currentExercise {
                VStack(spacing: 16) {
                    HStack {
                        Button { exit() } label: { Image(systemName: "xmark") }
                        ProgressView(value: viewModel.progress)
                        HStack(spacing: 4) {
                            Image(systemName: "heart.fill").foregroundStyle(.red)
                            Text(HeartsManager.shared.isUnlimited ? "∞" : "\(HeartsManager.shared.hearts)").font(AppFont.interBold(17)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                    }
                    .padding(.horizontal, 20)

                    SentenceBuilderView(
                        title: "Переклади речення на англійську",
                        promptText: exercise.nativeText,
                        correctTokens: exercise.answerTokens,
                        decoys: decoys(for: exercise),
                        categoryId: categoryId,
                        audioPlayer: audioPlayer,
                        audioText: exercise.answerText,
                        audioAssetName: exercise.audioAsset,
                        onAnswer: { handleAnswer($0) }
                    )
                    .id("\(exercise.id)_\(viewModel.attemptToken)")
                    Spacer()
                }
                .padding(.top, 24)
            } else {
                // Остання вправа вже пройдена — секція завершується і
                // fullScreenCover от-от закриється; показуємо порожній
                // екран замість "голого" заголовка з прогресом/серцями.
                Color.clear
            }
        }
        .onDisappear { exit() }
        .sheet(isPresented: $showHeartsLimitSheet, onDismiss: { exit() }) {
            LimitReachedSheetView(kind: .hearts)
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
        onExit(viewModel.remainingIds)
    }

    private func handleAnswer(_ isCorrect: Bool) {
        viewModel.answer(isCorrect: isCorrect)
        onProgress(viewModel.remainingIds)
        if viewModel.isFinished {
            finish()
        } else if !HeartsManager.shared.canPractice {
            showHeartsLimitSheet = true
        }
    }
}
