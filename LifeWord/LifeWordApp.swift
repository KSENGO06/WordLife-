import SwiftUI
import FirebaseCore
import GoogleSignIn

@main
struct LifeWordApp: App {
    private let contentRepository = BundledJSONContentRepository()

    init() {
        FontRegistrar.registerBundledFonts()
        FirebaseApp.configure()
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(
            clientID: FirebaseApp.app()?.options.clientID ?? ""
        )
        NotificationManager.configureForegroundPresentation()
    }

    var body: some Scene {
        WindowGroup {
            RootView(contentRepository: contentRepository)
                .onOpenURL { url in
                    GIDSignIn.sharedInstance.handle(url)
                }
                // Дизайн застосунку (кремово-рожевий декоративний фон,
                // кольори вправ тощо) зроблений лише під світлу тему.
                // Без цього на телефоні з темною темою системний текст
                // (наприклад заголовок слова у вправі) ставав білим, а
                // фон під ним лишався світлим — текст "зливався" і був
                // невидимий. Примусово тримаємо весь застосунок у
                // світлій темі незалежно від теми телефону користувача.
                .preferredColorScheme(.light)
        }
    }
}
