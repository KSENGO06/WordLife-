import Foundation

struct GetWordsUseCase {
    let repository: ContentRepository

    /// excludeKnown: true — прибрати слова, позначені "Знаю" (KnownWordsStore),
    /// з результату. Використовують лише місця, що будують пул для РЕАЛЬНИХ
    /// вправ (переклад, рівні тощо) — картки слів і Словник, навпаки,
    /// викликають це з excludeKnown: false (за замовчуванням), бо там людина
    /// має бачити УСІ слова категорії, просто з позначкою "Знаю" на позначених.
    func execute(categoryId: String, excludeKnown: Bool = false) async throws -> [Word] {
        let allWords = try await repository.loadWords()
        let filtered = allWords.filter { $0.categoryId == categoryId }
        guard excludeKnown else { return filtered }

        // Якщо позначено геть усі слова категорії — все одно показуємо
        // повний список, інакше вправи лишились би зовсім порожні.
        let knownIds = KnownWordsStore.knownIds()
        let unknown = filtered.filter { !knownIds.contains($0.id) }
        return unknown.isEmpty ? filtered : unknown
    }
}
