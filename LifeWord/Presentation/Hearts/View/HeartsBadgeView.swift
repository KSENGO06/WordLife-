import SwiftUI

/// Невеликий індикатор сердець, що плаває поверх усіх чотирьох вкладок
/// (Головна, Категорії, Словник, Профіль) і будь-якого екрана, відкритого
/// з них через NavigationStack — тап у будь-який момент показує, скільки
/// сердець лишилось і скільки чекати до наступного (HeartsStatusSheetView).
/// Монтується один раз у MainTabView як .overlay на TabView, тож видно
/// "з будь-якої частини додатку", як і просила Ксеня. Під час самих вправ
/// (вони відкриваються через fullScreenCover і перекривають увесь екран,
/// включно з цим бейджем) уже є свій лічильник сердець у шапці вправи,
/// тож дублювати тут нема потреби.
struct HeartsBadgeView: View {
    @State private var showSheet = false

    var body: some View {
        Button {
            showSheet = true
        } label: {
            // Просто червоне серце + число, без капсули-фону, обводки й тіні —
            // Ксеня попросила прибрати декоративне "скло" навколо і лишити
            // лаконічну іконку, як у звичайних індикаторів життів.
            HStack(spacing: 4) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.red)
                Text(HeartsManager.shared.isUnlimited ? "∞" : "\(HeartsManager.shared.hearts)")
                    .font(AppFont.interBold(15))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showSheet) {
            HeartsStatusSheetView()
        }
    }
}

#Preview {
    HeartsBadgeView()
}
