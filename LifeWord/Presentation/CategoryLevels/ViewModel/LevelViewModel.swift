import Observation
@Observable
final class LevelViewModel {
    private var queue: [SentenceExercise]
    private let all: [SentenceExercise]
    let sectionType: LevelSectionType

    var isFinished = false
    /// Унікальний "номер спроби", що зростає з кожним answer() — навіть коли
    /// та сама вправа повертається в чергу (остання вправа, неправильна
    /// відповідь). View використовує його разом з exercise.id для .id(),
    /// щоб SwiftUI завжди перестворював @State вправи (isChecked/selected),
    /// а не лишав стару позначену відповідь, яку можна ненавмисно надіслати
    /// ще раз повторним тапом і втратити кілька сердець за одну помилку.
    private(set) var attemptToken = 0

    init(sentences: [SentenceExercise], sectionType: LevelSectionType, resumingIds: [String]? = nil) {
        self.all = sentences
        if let resumingIds {
            let byId = Dictionary(uniqueKeysWithValues: sentences.map { ($0.id, $0) })
            self.queue = resumingIds.compactMap { byId[$0] }
        } else {
            self.queue = sentences.shuffled()
        }
        self.sectionType = sectionType
    }

    var currentExercise: SentenceExercise? { queue.first }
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
            if queue.isEmpty {
                isFinished = true
            }
        } else {
            HeartsManager.shared.loseHeart()
            queue.append(exercise)
        }
    }
}
