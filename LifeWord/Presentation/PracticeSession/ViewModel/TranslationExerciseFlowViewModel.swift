import Observation

/// Черга вправ "Переклади речення" (TranslationExerciseFlowView) — той самий
/// підхід, що й LevelViewModel/SentenceChoiceViewModel: неправильна відповідь
/// забирає серце й повертається в кінець черги на повторну спробу, а не
/// просто пропускається. Раніше ця вправа мала власний currentIndex/correctCount
/// прямо у View — без втрати сердець, без повторної спроби неправильних речень
/// і без збереження прогресу при виході (на відміну від решти вправ категорії).
@Observable
final class TranslationExerciseFlowViewModel {
    private var queue: [TranslationExercise]
    private let all: [TranslationExercise]

    var isFinished = false
    /// Номер спроби — зростає з кожним answer(), щоб .id() у View завжди
    /// змінювався і скидав стан вправи, навіть коли та сама (остання) вправа
    /// повертається в чергу після неправильної відповіді.
    private(set) var attemptToken = 0

    init(exercises: [TranslationExercise], resumingIds: [String]? = nil) {
        self.all = exercises
        if let resumingIds {
            let byId = Dictionary(uniqueKeysWithValues: exercises.map { ($0.id, $0) })
            self.queue = resumingIds.compactMap { byId[$0] }
        } else {
            self.queue = exercises.shuffled()
        }
    }

    var currentExercise: TranslationExercise? { queue.first }
    var remainingIds: [String] { queue.map { $0.id } }

    var progress: Double {
        guard !all.isEmpty else { return 0 }
        return Double(all.count - queue.count) / Double(all.count)
    }

    func answer(isCorrect: Bool) {
        guard !queue.isEmpty else { return }
        attemptToken += 1
        let exercise = queue.removeFirst()
        if isCorrect {
            if queue.isEmpty { isFinished = true }
        } else {
            HeartsManager.shared.loseHeart()
            queue.append(exercise)
        }
    }
}
