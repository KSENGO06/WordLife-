import Foundation

enum PracticeSectionType: String, Identifiable, CaseIterable {
    case checkNative
    case checkTarget
    case matching

    var id: String { rawValue }

    var title: String {
        switch self {
        case .checkNative: return "Переклад на українську"
        case .checkTarget: return "Переклад на англійську"
        case .matching: return "Підбір пар"
        }
    }

    var subtitle: String { "Розширюй словниковий запас" }

    /// Custom icon to drop into Assets.xcassets (falls back to an SF Symbol until it's there).
    var iconAssetName: String { "exercise_\(rawValue)" }

    var symbolName: String {
        switch self {
        case .checkNative: return "character.book.closed.fill"
        case .checkTarget: return "textformat.abc"
        case .matching: return "link"
        }
    }
}
