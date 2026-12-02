import Foundation

/// Керує спільним лічильником підказок на весь застосунок — так само, як
/// HeartsManager керує серцями (не окремо для кожної категорії). Ліміт: 10
/// підказок на весь LifeWord. Коли підказки витрачено, вони поступово
/// поповнюються з часом (1 підказка на 30 хв від моменту, коли почали
/// витрачати) — крім підписки: з isPremium підказки безкінечні й лічильник
/// не витрачається.
final class HintsManager {
    static let shared = HintsManager()

    static let maxHints = 5
    static let regenInterval: TimeInterval = 30 * 60 // 30 хв на 1 підказку

    private let usedKey = "hints.used"
    private let lastUseKey = "hints.lastUseAt"

    private init() {}

    /// true, поки діє підписка — підказки тоді безкінечні.
    var isUnlimited: Bool { PremiumManager.shared.hasFullAccess }

    private var rawUsed: Int {
        UserDefaults.standard.integer(forKey: usedKey)
    }

    private var lastUseDate: Date? {
        UserDefaults.standard.object(forKey: lastUseKey) as? Date
    }

    /// Поповнює підказки на основі часу, що минув відтоді, як їх почали
    /// витрачати — та сама логіка, що й у HeartsManager.
    private func regenerateIfNeeded() {
        let used = rawUsed
        guard used > 0, let lastUse = lastUseDate else { return }
        let elapsed = Date().timeIntervalSince(lastUse)
        let regenerated = Int(elapsed / Self.regenInterval)
        guard regenerated > 0 else { return }
        let newUsed = max(0, used - regenerated)
        UserDefaults.standard.set(newUsed, forKey: usedKey)
        if newUsed == 0 {
            UserDefaults.standard.removeObject(forKey: lastUseKey)
        } else {
            let newLastUse = lastUse.addingTimeInterval(Double(regenerated) * Self.regenInterval)
            UserDefaults.standard.set(newLastUse, forKey: lastUseKey)
        }
    }

    /// Скільки підказок лишилось — спільне число на весь застосунок,
    /// незалежно від категорії чи рівня.
    func remainingHints() -> Int {
        regenerateIfNeeded()
        return max(0, Self.maxHints - rawUsed)
    }

    /// Чи можна ще скористатись підказкою.
    func canUseHint() -> Bool {
        isUnlimited || remainingHints() > 0
    }

    /// Використати підказку. Повертає true, якщо вдалось (був залишок або
    /// діє підписка), false — якщо ліміт вже вичерпано і підписки немає.
    @discardableResult
    func useHint() -> Bool {
        guard canUseHint() else { return false }
        guard !isUnlimited else { return true }
        regenerateIfNeeded()
        let used = rawUsed
        if used == 0 {
            UserDefaults.standard.set(Date(), forKey: lastUseKey)
        }
        UserDefaults.standard.set(used + 1, forKey: usedKey)
        return true
    }

    /// Час до наступної підказки, якщо їх зараз вичерпано; nil, якщо є
    /// вільні підказки (нема чого чекати).
    func timeUntilNextHint() -> TimeInterval? {
        regenerateIfNeeded()
        guard rawUsed > 0, let lastUse = lastUseDate else { return nil }
        let elapsed = Date().timeIntervalSince(lastUse)
        return Self.regenInterval - elapsed.truncatingRemainder(dividingBy: Self.regenInterval)
    }

    #if DEBUG
    func debugResetHints() {
        UserDefaults.standard.removeObject(forKey: usedKey)
        UserDefaults.standard.removeObject(forKey: lastUseKey)
    }
    #endif
}
