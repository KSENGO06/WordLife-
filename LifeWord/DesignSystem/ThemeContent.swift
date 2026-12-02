import Foundation

/// Ukrainian display copy for each `Theme` (the top-level grid cards on the
/// Categories screen) plus a fallback SF Symbol for when no photo is bundled
/// yet. The theme/category *content* itself (English words being taught)
/// stays in content.json — this is purely UI chrome layered on top of it.
enum ThemeContent {
    struct Entry {
        let title: String
        let subtitle: String
        let symbolName: String
    }

    private static let entries: [String: Entry] = [
        "daily-life": Entry(title: "Повсякденне життя", subtitle: "Базові слова про щоденну рутину.", symbolName: "sunrise.fill"),
        "home": Entry(title: "Дім", subtitle: "Слова про домівку і повсякденне життя.", symbolName: "house.fill"),
        "doctor": Entry(title: "Здоров’я", subtitle: "Слова про самопочуття та медицину.", symbolName: "cross.case.fill"),
        "food": Entry(title: "Їжа та напої", subtitle: "Слова про їжу, страви та напої.", symbolName: "fork.knife"),
        "outside": Entry(title: "У місті", subtitle: "Слова про двір, житло та пересування містом.", symbolName: "map.fill"),
        "character-emotions": Entry(title: "Характер та емоції", subtitle: "Слова про особистість, емоції та плани на майбутнє.", symbolName: "face.smiling.fill"),
        "kids": Entry(title: "Діти", subtitle: "Слова про вагітність, малюків та дитячі речі.", symbolName: "figure.2.and.child.holdinghands"),
        "family": Entry(title: "Люди та стосунки", subtitle: "Слова про сім’ю та стосунки.", symbolName: "person.2.fill"),
        "work": Entry(title: "Робота та кар’єра", subtitle: "Слова про офіс, посади та кар’єру.", symbolName: "briefcase.fill"),
        "education": Entry(title: "Освіта", subtitle: "Слова про навчання та школу.", symbolName: "book.fill"),
        "travel": Entry(title: "Подорожі", subtitle: "Слова про транспорт та подорожі.", symbolName: "airplane"),
        "technology": Entry(title: "Технології", subtitle: "Слова про гаджети та інтернет.", symbolName: "desktopcomputer"),
        "money": Entry(title: "Покупки та гроші", subtitle: "Слова про покупки та фінанси.", symbolName: "cart.fill"),
        "nature": Entry(title: "Природа", subtitle: "Слова про довкілля та природу.", symbolName: "leaf.fill"),
        "weather": Entry(title: "Погода", subtitle: "Слова про погоду та пори року.", symbolName: "cloud.sun.fill"),
        "sport": Entry(title: "Спорт", subtitle: "Слова про спорт та фізичну активність.", symbolName: "figure.run"),
        "hobbies": Entry(title: "Хобі та відпочинок", subtitle: "Слова про хобі та вільний час.", symbolName: "gamecontroller.fill"),
        "entertainment": Entry(title: "Розваги", subtitle: "Слова про фільми, музику та медіа.", symbolName: "tv.fill"),
        "fashion": Entry(title: "Одяг та стиль", subtitle: "Слова про одяг та моду.", symbolName: "tshirt.fill"),
        "time": Entry(title: "Час та планування", subtitle: "Слова про час, розклади та плани.", symbolName: "clock.fill"),
        "law": Entry(title: "Закон та суспільство", subtitle: "Слова про закони та суспільство.", symbolName: "building.columns.fill"),
        "communication": Entry(title: "Спілкування", subtitle: "Слова про спілкування та думки.", symbolName: "bubble.left.and.bubble.right.fill"),
    ]

    /// Looks up the Ukrainian copy for a theme id. Falls back to the theme's
    /// own (English) name if it isn't mapped yet, so a new theme in
    /// content.json never breaks the screen — it just shows untranslated
    /// until someone adds an entry above.
    static func entry(for themeId: String, fallbackName: String) -> Entry {
        entries[themeId] ?? Entry(
            title: fallbackName,
            subtitle: "Слова про \(fallbackName).",
            symbolName: "square.grid.2x2.fill"
        )
    }
}
