import SwiftUI

struct TranslationCheckView: View {
    @State private var viewModel: TranslationCheckViewModel
    @State private var didFinishOrExit = false
    @State private var showHeartsLimitSheet = false
    let audioPlayer: AudioPlayer
    let onComplete: () -> Void
    let onExit: ([String]) -> Void
    /// Викликається одразу після КОЖНОЇ відповіді (а не лише при виході) —
    /// щоб прогрес "які слова ще лишились" зберігався миттєво і не губився,
    /// якщо застосунок закриється/завершиться системою (наприклад коли
    /// користувач просто згортає застосунок на екрані "Закінчились серця"
    /// замість того щоб явно його закрити).
    var onProgress: ([String]) -> Void = { _ in }

    init(words: [Word], direction: TranslationDirection, resumingIds: [String]? = nil, audioPlayer: AudioPlayer, onComplete: @escaping () -> Void, onExit: @escaping ([String]) -> Void, onProgress: @escaping ([String]) -> Void = { _ in }) {
        _viewModel = State(wrappedValue: TranslationCheckViewModel(words: words, direction: direction, resumingIds: resumingIds))
        self.audioPlayer = audioPlayer
        self.onComplete = onComplete
        self.onExit = onExit
        self.onProgress = onProgress
    }

    var body: some View {
        Group {
            if let word = viewModel.currentWord {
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

                    ChooseTranslationExerciseView(
                        word: word,
                        options: viewModel.currentOptions,
                        direction: viewModel.direction,
                        audioPlayer: audioPlayer
                    ) { isCorrect in
                        viewModel.answer(isCorrect: isCorrect)
                        onProgress(viewModel.remainingIds)
                        if viewModel.isFinished {
                            finish()
                        } else if !HeartsManager.shared.canPractice {
                            showHeartsLimitSheet = true
                        }
                    }
                    .id("\(word.id)_\(viewModel.attemptToken)")
                    Spacer()
                }
                .padding(.top, 24)
            } else {
                // Останнє слово вже відповіли — секція завершується і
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
}
