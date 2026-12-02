import Foundation
import Observation

/// Tracks which categories the user has already opened at least once, so a
/// "NEW" badge on a newly-added category (`Category.isNew == true`)
/// disappears after its first visit instead of showing forever.
@Observable
final class SeenCategoriesManager {
    static let shared = SeenCategoriesManager()

    private let key = "categories.seenIds"
    private(set) var seenIds: Set<String>

    private init() {
        let stored = UserDefaults.standard.stringArray(forKey: key) ?? []
        seenIds = Set(stored)
    }

    func hasSeen(_ categoryId: String) -> Bool {
        seenIds.contains(categoryId)
    }

    func markSeen(_ categoryId: String) {
        guard !seenIds.contains(categoryId) else { return }
        seenIds.insert(categoryId)
        UserDefaults.standard.set(Array(seenIds), forKey: key)
    }
}
