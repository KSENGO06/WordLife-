import Foundation

/// Прості id слів, які користувач позначив як "вже знаю" — постійне
/// збереження в UserDefaults (той самий підхід, що й CategoryProgressStore /
/// HintsManager). Позначені слова виключаються з вправ категорії
/// (GetWordsUseCase), щоб не доводилось практикувати те, що людина й так
/// знає — але картка в "Словнику" й сам факт позначки лишаються видимі
/// завжди, це просто фільтр для вправ, а не видалення слова.
enum KnownWordsStore {
    private static let key = "knownWordIds"

    static func knownIds() -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
    }

    static func isKnown(_ wordId: String) -> Bool {
        knownIds().contains(wordId)
    }

    static func setKnown(_ known: Bool, for wordId: String) {
        var ids = knownIds()
        if known {
            ids.insert(wordId)
        } else {
            ids.remove(wordId)
        }
        UserDefaults.standard.set(Array(ids), forKey: key)
    }

    static func toggle(_ wordId: String) {
        setKnown(!isKnown(wordId), for: wordId)
    }
}
