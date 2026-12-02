import Foundation

enum LevelSectionType: String, CaseIterable, Identifiable {
    case puzzleTarget
    case puzzleNative
    case listening
    case fillBlank
    case sentenceChoice

    var id: String { rawValue }

    var title: String {
        switch self {
        case .puzzleTarget: return "Пазл англійською"
        case .puzzleNative: return "Пазл українською"
        case .listening: return "Аудіювання"
        case .fillBlank: return "Вікторина"
        case .sentenceChoice: return "Правильні речення"
        }
    }

    var subtitle: String {
        switch self {
        case .fillBlank: return "Заповни пропуск"
        case .sentenceChoice: return "Вибери правильні варіанти"
        default: return "Склади речення"
        }
    }

    /// Custom icon to drop into Assets.xcassets (falls back to an SF Symbol until it's there).
    var iconAssetName: String { "exercise_\(rawValue)" }

    var symbolName: String {
        switch self {
        case .puzzleTarget, .puzzleNative: return "puzzlepiece.fill"
        case .listening: return "headphones"
        case .fillBlank: return "square.and.pencil"
        case .sentenceChoice: return "checklist"
        }
    }

    static let level1Cases: [LevelSectionType] = [.puzzleTarget, .puzzleNative, .listening, .fillBlank]
    static let level2Cases: [LevelSectionType] = [.puzzleTarget, .puzzleNative, .listening, .sentenceChoice]
}
