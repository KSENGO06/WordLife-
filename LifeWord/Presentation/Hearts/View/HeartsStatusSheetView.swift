import SwiftUI

/// Нижній аркуш зі статусом сердець — відкривається з HeartsBadgeView
/// (бейдж, видний з будь-якого екрана поза вправами). На відміну від
/// LimitReachedSheetView, яка з'являється ПРИМУСОВО лише в момент, коли
/// серця скінчились, цей аркуш можна відкрити будь-коли — просто
/// перевірити, скільки сердець лишилось і скільки чекати до наступного.
struct HeartsStatusSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showPaywall = false

    private var hearts: Int { HeartsManager.shared.hearts }
    private var isUnlimited: Bool { HeartsManager.shared.isUnlimited }
    private var isFull: Bool { hearts >= HeartsManager.maxHearts }

    private var mascotPose: MascotView.Pose {
        if isUnlimited || isFull { return .celebrating }
        if hearts == 0 { return .sad }
        return .resting
    }

    private var title: String {
        isUnlimited ? "Необмежені серця" : "\(hearts) / \(HeartsManager.maxHearts) сердець"
    }

    private var subtitle: String {
if isUnlimited { return "З LifeWord Plus серця ніколи не закінчуються." }
        if isFull { return "Усі серця на місці — вчись скільки хочеш!" }
        return "За кожну помилку у вправі втрачається одне серце. Серця відновлюються самі з часом."
    }

    var body: some View {
        VStack(spacing: 10) {
            MascotView(pose: mascotPose, size: 160)
                .padding(.top, 8)

            VStack(spacing: 6) {
                Text(title)
                    .font(.custom("PlayfairDisplay-Bold", size: 28))
                    .multilineTextAlignment(.center)
                Text(subtitle)
                    .font(.custom("Inter-Regular", size: 17))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
            }

            if !isUnlimited, !isFull, let interval = HeartsManager.shared.timeUntilNextHeart {
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    let remaining = HeartsManager.shared.timeUntilNextHeart ?? interval
                    HStack(spacing: 6) {
                        Text("Наступне серце через")
                            .font(.custom("Inter-Medium", size: 16))
                            .foregroundStyle(.secondary)
                        Text(formattedCountdown(remaining))
                            .font(.custom("Inter-SemiBold", size: 22))
                    }
                    .padding(.top, 2)
                }
            }

            VStack(spacing: 10) {
                if !isUnlimited {
                    Button("Перейти на LifeWord Plus") {
                        showPaywall = true
                    }
                    .buttonStyle(PrimaryButtonStyle(font: .custom("Inter-Bold", size: 20)))
                }

                Button("Закрити") {
                    dismiss()
                }
                .buttonStyle(SecondaryButtonStyle(font: .custom("Inter-Bold", size: 20)))
            }
            .padding(.horizontal, 24)
            .padding(.top, 6)
        }
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $showPaywall) {
            PaywallView()
        }
    }

    private func formattedCountdown(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            HeartsStatusSheetView()
        }
}
