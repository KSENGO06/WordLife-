import SwiftUI
import StoreKit

/// Пропозиція підписки — з'являється, коли закінчились серця/підказки, або
/// коли людина сама тисне "Go to LifeWord Plus" у профілі.
///
/// Ціни тягнуться наживо з StoreKit (`PremiumManager.monthlyProduct` /
/// `yearlyProduct`) — локально через LifeWord.storekit, доки немає App
/// Store Connect продуктів, а потім автоматично ті самі, щойно продукти
/// там з'являться з тими ж product ID. Якщо продукт ще не підвантажився —
/// показуємо запасну (нелокалізовану) ціну, щоб екран не був порожнім.
struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss

    private enum Plan: Equatable {
        case monthly
        case yearly
    }

    @State private var selectedPlan: Plan = .yearly
    @State private var isPurchasing = false
    @State private var purchaseErrorMessage: String?

    private var selectedProduct: Product? {
        switch selectedPlan {
        case .monthly: return PremiumManager.shared.monthlyProduct
        case .yearly: return PremiumManager.shared.yearlyProduct
        }
    }

    var body: some View {
        if PremiumManager.purchasesAvailable {
            paywall
        } else {
            comingSoon
        }
    }

    /// Поки покупки недоступні — дружнє «скоро буде» замість оплати
    private var comingSoon: some View {
        VStack(spacing: 20) {
            header
            Spacer()
            MascotView(pose: .loading, size: 176)
            VStack(spacing: 10) {
                Text("LifeWord Plus — вже скоро")
                    .font(AppFont.playfairBold(28))
                    .multilineTextAlignment(.center)
                Text("Незабаром тут можна буде оформити підписку з необмеженими серцями й підказками. А поки серця й підказки відновлюються самі — по одному кожні 30 хвилин.")
                    .font(.appBodyRegular)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 28)
            Spacer()
            Button {
                dismiss()
            } label: {
                Text("Зрозуміло")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.primary)
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .appScreenBackground()
    }

    private var paywall: some View {
        ScrollView {
            VStack(spacing: 24) {
                header

                MascotView(pose: .loading, size: 176)
                    .padding(.top, 4)

                VStack(spacing: 10) {
                    Text("Вчись без обмежень")
                        .font(AppFont.playfairBold(30))
                        .multilineTextAlignment(.center)
                    Text("Залишайся в потоці — без браку серць чи підказок.")
                        .font(.appBodyRegular)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 28)

                featureCard

                planPicker

                Button {
                    purchase()
                } label: {
                    if isPurchasing {
                        ProgressView()
                            .tint(.white)
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Почати з LifeWord Plus")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.primary)
                .padding(.horizontal, 20)
                .disabled(isPurchasing || selectedProduct == nil)

                Text("Ти зможеш переглянути умови підписки та ціну перед підтвердженням.")
                    .font(.appCaption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                legalLinks
                    .padding(.bottom, 12)
            }
        }
        .appScreenBackground()
        .task {
            await PremiumManager.shared.loadProducts()
        }
        .alert(
            "Не вдалося завершити покупку",
            isPresented: Binding(
                get: { purchaseErrorMessage != nil },
                set: { if !$0 { purchaseErrorMessage = nil } }
            )
        ) {
            Button("Гаразд", role: .cancel) {}
        } message: {
            Text(purchaseErrorMessage ?? "")
        }
    }

    private func purchase() {
        guard let product = selectedProduct else { return }
        isPurchasing = true
        Task {
            do {
                try await PremiumManager.shared.purchase(product)
                isPurchasing = false
                if PremiumManager.shared.isPremium {
                    dismiss()
                }
            } catch PremiumError.userCancelled {
                // Людина сама закрила системний аркуш покупки — без алерту.
            } catch {
                purchaseErrorMessage = error.localizedDescription
            }
            isPurchasing = false
        }
    }

    // MARK: - Privacy Policy / Terms of Use

    /// Посилання, яких вимагає Apple для будь-якого екрана з підпискою
    /// (App Store Guideline 3.1.2) — відкриваються в Safari, самі сторінки
    /// лежать у репозиторії застосунку (docs/) і роздаються через GitHub
    /// Pages.
    private var legalLinks: some View {
        HStack(spacing: 6) {
            Link("Політика конфіденційності", destination: URL(string: "https://ksengo06.github.io/WordLife-/privacy-policy.html")!)
            Text("·")
                .foregroundStyle(.secondary)
            Link("Умови використання", destination: URL(string: "https://ksengo06.github.io/WordLife-/terms-of-use.html")!)
        }
        .font(.appCaption)
    }

    // MARK: - Шапка

    private var header: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.appAccent)
                    .frame(width: 32, height: 32)
            }

            Spacer(minLength: 0)

            Text("LifeWord Plus")
                .font(.appTitleM)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Spacer(minLength: 0)

            // Порожній простір того ж розміру, що й кнопка зліва — щоб
            // заголовок справді був по центру, а не зміщений праворуч.
            Color.clear.frame(width: 32, height: 32)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // MARK: - Переваги підписки

    private var featureCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            benefitRow(icon: "infinity", text: "Необмежені серця — без очікування на відновлення")
            benefitRow(icon: "lightbulb.fill", text: "Необмежені підказки в кожній категорії")
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
        .padding(.horizontal, 20)
    }

    private func benefitRow(icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.appAccent)
                .frame(width: 24)
            Text(text)
                .font(.appBodyRegular)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Вибір плану

    /// Ціна — з `product.displayPrice` (вже локалізована App Store'ом під
    /// валюту й регіон користувача), поки продукт не підвантажився —
    /// запасний нелокалізований напис, щоб екран не блимав порожнечею.
    private var planPicker: some View {
        HStack(spacing: 12) {
            planCard(
                title: "Щомісяця",
                price: PremiumManager.shared.monthlyProduct?.displayPrice ?? "…",
                priceSuffix: "/міс",
                subtitle: "Скасування у будь-який момент",
                isSelected: selectedPlan == .monthly
            ) {
                selectedPlan = .monthly
            }
            planCard(
                title: "Щороку",
                price: PremiumManager.shared.yearlyProduct?.displayPrice ?? "…",
                priceSuffix: "/рік",
                subtitle: "Найвигідніший план",
                isSelected: selectedPlan == .yearly
            ) {
                selectedPlan = .yearly
            }
        }
        .padding(.horizontal, 20)
    }

    private func planCard(title: String, price: String, priceSuffix: String, subtitle: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title.uppercased())
                    .font(.appCaption2)
                    .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)

                (Text(price).font(AppFont.interBold(20)) + Text(priceSuffix).font(.appCaption))
                    .foregroundStyle(isSelected ? .white : .primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(subtitle)
                    .font(.appCaption)
                    .foregroundStyle(isSelected ? .white.opacity(0.85) : .secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(isSelected ? Color.appAccent : Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(isSelected ? Color.clear : Color.appAccent.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
