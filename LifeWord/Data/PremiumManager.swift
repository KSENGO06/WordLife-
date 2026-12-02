import Foundation
import Observation
import StoreKit
import Security
import FirebaseFirestore

enum PremiumError: LocalizedError {
    case purchaseFailed
    case userCancelled
    case pending
    case verificationFailed

    var errorDescription: String? {
        switch self {
        case .purchaseFailed: return "Щось пішло не так з покупкою. Спробуй ще раз."
        case .userCancelled: return "Покупку скасовано."
        case .pending: return "Твоя покупка очікує підтвердження (напр. Ask to Buy)."
        case .verificationFailed: return "Не вдалось підтвердити цю покупку в App Store."
        }
    }
}

enum PromoCodeError: LocalizedError {
    case invalidCode
    case networkError

    var errorDescription: String? {
        switch self {
        case .invalidCode: return "Цей промокод недійсний."
        case .networkError: return "Не вдалось перевірити код. Перевір інтернет і спробуй ще раз."
        }
    }
}

/// Реальні покупки через StoreKit 2 — дві підписки (місячна/річна) в одній
/// subscription group "LifeWord Plus"; апгрейд/даунгрейд між ними StoreKit
/// бере на себе сам.
///
/// Для локального тестування в Xcode (без жодного продукту в App Store
/// Connect) у схемі запуску підключений `LifeWord.storekit` — Xcode видає
/// ті самі product ID з тестовими цінами, і весь флоу нижче (покупка,
/// Transaction.updates, currentEntitlements) працює так само, як з реальним
/// App Store Connect. Коли продукти будуть створені в App Store Connect з
/// такими ж product ID — міняти тут нічого не треба.
///
/// `isPremium` — єдине, що читає решта застосунку (HeartsManager,
/// HintsManager, ProfileView) — завжди перераховується з
/// `Transaction.currentEntitlements`, тобто це не прапорець, який можна
/// випадково "забути" скинути: якщо підписка закінчилась чи повернули
/// гроші, isPremium сам стане false при наступному оновленні.
@Observable
final class PremiumManager {
    static let shared = PremiumManager()

    enum ProductID: String, CaseIterable {
        case monthly = "ksengo.LifeWord.plus.monthly"
        case yearly = "ksengo.LifeWord.plus.yearly"
    }

    /// Кешований прапорець — лише щоб UI міг намалювати правильний стан
    /// одразу при старті застосунку, до першої відповіді від StoreKit
    /// (запит currentEntitlements не миттєвий). Джерело правди завжди
    /// `refreshEntitlements()`, яка перезаписує це значення.
    private let cacheKey = "premium.isSubscribed"

    private(set) var isPremium: Bool

    /// Безкоштовний запуск: поки true, кожен, хто відкрив застосунок, НАЗАВЖДИ
    /// отримує повний доступ («ранній користувач»). Коли покупки запрацюють —
    /// постав false у наступній версії: обмеження будуть лише для нових людей.
    static let freeLaunchPeriod = false

    /// Поки угода з банком не активна, купити підписку не можна — пейвол
    /// показує «Скоро буде». Коли покупки запрацюють — постав true.
    static let purchasesAvailable = false

    /// Ранній користувач — повний доступ назавжди (Keychain переживає
    /// перевстановлення і переходить на новий iPhone через iCloud Keychain)
    private(set) var isEarlyAccess = false

    /// Необмежені серця й підказки, і всі вправи завжди відкриті:
    /// підписка або промокод (безкоштовний ранній доступ назавжди).
    var hasFullAccess: Bool { isPremium || isEarlyAccess }
    private(set) var monthlyProduct: Product?
    private(set) var yearlyProduct: Product?

    private var transactionListener: Task<Void, Never>?

    private init() {
        isPremium = UserDefaults.standard.bool(forKey: cacheKey)
        isEarlyAccess = EarlyAccessKeychain.isGranted
        transactionListener = Self.makeTransactionListener { [weak self] in
            await self?.refreshEntitlements()
        }
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    deinit {
        transactionListener?.cancel()
    }

    /// Підвантажує самі продукти (ціни, локалізовані назви) — викликається
    /// при старті і ще раз з PaywallView.task, щоб екран точно мав свіжі
    /// дані, навіть якщо перший запит у init ще не встиг завершитись.
    @MainActor
    func loadProducts() async {
        do {
            let products = try await Product.products(for: ProductID.allCases.map(\.rawValue))
            monthlyProduct = products.first { $0.id == ProductID.monthly.rawValue }
            yearlyProduct = products.first { $0.id == ProductID.yearly.rawValue }
        } catch {
            // Тихо — PaywallView показує запасну (нелокалізовану) ціну,
            // якщо продукти ще не підвантажились чи недоступні.
        }
    }

    /// Купівля конкретного продукту (`monthlyProduct` чи `yearlyProduct` з
    /// PaywallView). Кидає `PremiumError`, якщо людина скасувала, покупка
    /// в очікуванні (Ask to Buy) чи не пройшла перевірку.
    @MainActor
    func purchase(_ product: Product) async throws {
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            let transaction = try Self.checkVerified(verification)
            await transaction.finish()
            await refreshEntitlements()
        case .userCancelled:
            throw PremiumError.userCancelled
        case .pending:
            throw PremiumError.pending
        @unknown default:
            throw PremiumError.purchaseFailed
        }
    }

    /// "Restore Purchases" — синхронізується з App Store (підтягує покупки
    /// з попередніх встановлень / інших пристроїв під тим самим Apple ID)
    /// і одразу перераховує isPremium.
    @MainActor
    func restorePurchases() async throws {
        try await AppStore.sync()
        await refreshEntitlements()
    }

    /// Промокод — багаторазовий, перевіряється у Firestore (колекція
    /// "promoCodes", id документа = код у верхньому регістрі, поле
    /// `active: true`), тож нові коди можна додавати/вимикати без
    /// оновлення застосунку. Після вдалої активації — назавжди (Keychain,
    /// як і ранній доступ): безкінечні серця й підказки, усі вправи
    /// відкриті (hasFullAccess), код можна використати повторно з іншого
    /// пристрою тим самим чи іншим людям.
    @MainActor
    func redeemPromoCode(_ rawCode: String) async throws {
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !code.isEmpty else { throw PromoCodeError.invalidCode }
        let snapshot: DocumentSnapshot
        do {
            snapshot = try await Firestore.firestore().collection("promoCodes").document(code).getDocument()
        } catch {
            throw PromoCodeError.networkError
        }
        guard snapshot.exists, (snapshot.data()?["active"] as? Bool) == true else {
            throw PromoCodeError.invalidCode
        }
        EarlyAccessKeychain.grant()
        isEarlyAccess = true
    }

    /// Перечитує всі чинні права доступу з App Store і виставляє isPremium —
    /// єдине місце, де це значення насправді змінюється.
    @MainActor
    private func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            guard let transaction = try? Self.checkVerified(result) else { continue }
            if ProductID.allCases.map(\.rawValue).contains(transaction.productID), transaction.revocationDate == nil {
                active = true
            }
        }
        isPremium = active
        UserDefaults.standard.set(active, forKey: cacheKey)
    }

    /// Слухає Transaction.updates у фоні — покриває випадки поза прямою
    /// покупкою в цьому екрані: підписка оформлена на іншому пристрої,
    /// автопродовження, повернення коштів, Ask to Buy підтверджено пізніше.
    private static func makeTransactionListener(onUpdate: @escaping () async -> Void) -> Task<Void, Never> {
        Task.detached {
            for await result in Transaction.updates {
                if let transaction = try? checkVerified(result) {
                    await transaction.finish()
                }
                await onUpdate()
            }
        }
    }

    private static func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw PremiumError.verificationFailed
        case .verified(let safe):
            return safe
        }
    }

    #if DEBUG
    /// Скидає лише локальний кеш-прапорець — реальну тестову транзакцію
    /// (створену через LifeWord.storekit в симуляторі) це НЕ видаляє, тож
    /// `refreshEntitlements()` може одразу повернути isPremium назад у true.
    /// Щоб дійсно "скасувати" тестову підписку під час розробки — в Xcode
    /// Debug ▸ StoreKit ▸ Manage Transactions видали транзакцію вручну.
    func debugReset() {
        isPremium = false
        UserDefaults.standard.set(false, forKey: cacheKey)
    }
    #endif
}


// MARK: - Ранній доступ у Keychain

private enum EarlyAccessKeychain {
    private static let service = "ksengo.LifeWord"
    private static let account = "earlyAccess"

    private static var baseQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account,
         kSecAttrSynchronizable as String: kSecAttrSynchronizableAny]
    }

    static var isGranted: Bool {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        if SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess { return true }
        return UserDefaults.standard.bool(forKey: "earlyAccess.v1")
    }

    static func grant() {
        UserDefaults.standard.set(true, forKey: "earlyAccess.v1")
        var item = baseQuery
        item[kSecAttrSynchronizable as String] = kCFBooleanTrue
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        item[kSecValueData as String] = Data("1".utf8)
        _ = SecItemAdd(item as CFDictionary, nil)
    }
}
