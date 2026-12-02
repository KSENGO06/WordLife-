import Foundation

/// Секції екрану "Закріплення" для категорії фразових дієслів: спершу ті самі
/// три вправи, що й у звичайних словах (переклад в обидва боки, мечинг —
/// вони працюють з масивом Word напряму, тож переносяться без змін),
/// а потім дві вправи, специфічні для фразових дієслів.
enum PhrasalSectionType: String, CaseIterable, Identifiable {
    case checkNative
    case checkTarget
    case matching
    case translateBuild
    case clozeText

    var id: String { rawValue }

    var title: String {
        switch self {
        case .checkNative: return "Переклад на українську"
        case .checkTarget: return "Переклад на англійську"
        case .matching: return "Підбір пар"
        case .translateBuild: return "Переклад речень"
        case .clozeText: return "Заповнення пропусків"
        }
    }

    var subtitle: String {
        switch self {
        case .translateBuild: return "Склади речення зі слів"
        case .clozeText: return "Впиши правильні слова"
        default: return "Розширюй словниковий запас"
        }
    }

    /// Custom icon to drop into Assets.xcassets (falls back to an SF Symbol until it's there).
    var iconAssetName: String { "exercise_\(rawValue)" }

    var symbolName: String {
        switch self {
        case .checkNative: return "character.book.closed.fill"
        case .checkTarget: return "textformat.abc"
        case .matching: return "link"
        case .translateBuild: return "puzzlepiece.fill"
        case .clozeText: return "square.and.pencil"
        }
    }
}
