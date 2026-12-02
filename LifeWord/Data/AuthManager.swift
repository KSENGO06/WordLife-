import Foundation
import Observation
import UIKit
import AuthenticationServices
import FirebaseAuth
import FirebaseCore
import GoogleSignIn

/// Авторизований користувач — те, що читає решта застосунку.
struct AppUser: Equatable {
    let uid: String
    let email: String
    var displayName: String
}

enum AuthError: LocalizedError {
    case nameEmpty
    case emailEmpty
    case passwordTooShort
    case firebase(String)

    var errorDescription: String? {
        switch self {
        case .nameEmpty: return "Введи своє ім'я."
        case .emailEmpty: return "Введи свою електронну пошту."
        case .passwordTooShort: return "Пароль має містити щонайменше 6 символів."
        case .firebase(let message): return message
        }
    }
}

/// Реальна автентифікація через Firebase Auth (email/пароль). Решта
/// застосунку читає лише `AuthManager.shared.currentUser` / `isSignedIn`,
/// тож усі деталі Firebase залишаються тут, в одному файлі.
///
/// Вхід через Google (`signInWithGoogle`) — реалізований по-справжньому,
/// через GoogleSignIn SDK + Firebase-креденшл.
///
/// Вхід через Apple (`signInWithApple`) — так само по-справжньому, через
/// AppleSignInCoordinator (загортає ASAuthorizationController в async) +
/// Firebase OAuthProvider.appleCredential. Запрацює на пристрої лише
/// після того, як в Xcode (Signing & Capabilities) додано можливість
/// "Sign In with Apple" — для цього потрібен активний Apple Developer
/// акаунт із прив'язаною командою (Team).
@Observable
final class AuthManager: NSObject {
    static let shared = AuthManager()

    private(set) var currentUser: AppUser?
    private var handle: AuthStateDidChangeListenerHandle?
    private let appleSignInCoordinator = AppleSignInCoordinator()

    private override init() {
        super.init()
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, firebaseUser in
            self?.currentUser = firebaseUser.map {
                AppUser(uid: $0.uid, email: $0.email ?? "", displayName: $0.displayName ?? "")
            }
        }
    }

    var isSignedIn: Bool { currentUser != nil }

    @MainActor
    func signUp(name: String, email: String, password: String) async throws {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw AuthError.nameEmpty }
        guard password.count >= 6 else { throw AuthError.passwordTooShort }

        do {
            let result = try await Auth.auth().createUser(withEmail: normalizedEmail, password: password)
            let changeRequest = result.user.createProfileChangeRequest()
            changeRequest.displayName = trimmedName
            try await changeRequest.commitChanges()
            currentUser = AppUser(uid: result.user.uid, email: result.user.email ?? normalizedEmail, displayName: trimmedName)
        } catch {
            throw AuthError.firebase(Self.message(for: error))
        }
    }

    @MainActor
    func signIn(email: String, password: String) async throws {
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let result = try await Auth.auth().signIn(withEmail: normalizedEmail, password: password)
            currentUser = AppUser(uid: result.user.uid, email: result.user.email ?? normalizedEmail, displayName: result.user.displayName ?? "")
        } catch {
            throw AuthError.firebase(Self.message(for: error))
        }
    }

    /// Реальне скидання пароля через Firebase: надсилає лист із посиланням
    /// на вказаний email. Викликається з посилання "Forgot password?" на
    /// екрані входу.
    @MainActor
    func sendPasswordReset(email: String) async throws {
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedEmail.isEmpty else { throw AuthError.emailEmpty }
        do {
            try await Auth.auth().sendPasswordReset(withEmail: normalizedEmail)
        } catch {
            throw AuthError.firebase(Self.message(for: error))
        }
    }

    /// Реальний вхід через Apple: системний екран Apple видає ASAuthorizationAppleIDCredential
    /// з identity-токеном, який разом з nonce передається в Firebase
    /// (OAuthProvider.appleCredential) — Firebase сам створює або
    /// підвантажує акаунт, так само, як signInWithGoogle.
    @MainActor
    func signInWithApple() async throws {
        do {
            let (credential, rawNonce) = try await appleSignInCoordinator.performSignIn()
            guard let appleIDToken = credential.identityToken,
                  let idTokenString = String(data: appleIDToken, encoding: .utf8) else {
                throw AuthError.firebase("Не вдалось отримати токен Apple ID.")
            }
            let firebaseCredential = OAuthProvider.appleCredential(
                withIDToken: idTokenString,
                rawNonce: rawNonce,
                fullName: credential.fullName
            )
            let authResult = try await Auth.auth().signIn(with: firebaseCredential)
            // Apple дає ім'я лише при ПЕРШОМУ вході з цим Apple ID — при
            // повторних signIn credential.fullName буде nil, тож довіряємо
            // Firebase displayName (він його вже запам'ятав з першого разу).
            let appleFullName = [credential.fullName?.givenName, credential.fullName?.familyName]
                .compactMap { $0 }
                .joined(separator: " ")
            currentUser = AppUser(
                uid: authResult.user.uid,
                email: authResult.user.email ?? credential.email ?? "",
                displayName: authResult.user.displayName ?? (appleFullName.isEmpty ? "" : appleFullName)
            )
        } catch let error as ASAuthorizationError where error.code == .canceled {
            // Людина сама закрила системний екран Apple — не показуємо помилку.
        } catch {
            throw AuthError.firebase(Self.message(for: error))
        }
    }

    /// Реальний вхід через Google: GoogleSignIn показує системний екран
    /// вибору акаунту, отриманий id-токен віддаємо Firebase, і Firebase
    /// сам створює або підвантажує акаунт.
    @MainActor
    func signInWithGoogle() async throws {
        guard let rootViewController = Self.rootViewController() else {
            throw AuthError.firebase("Не вдалось відкрити вікно входу.")
        }
        do {
            let googleResult = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)
            guard let idToken = googleResult.user.idToken?.tokenString else {
                throw AuthError.firebase("Не вдалось отримати токен Google.")
            }
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: googleResult.user.accessToken.tokenString
            )
            let authResult = try await Auth.auth().signIn(with: credential)
            currentUser = AppUser(
                uid: authResult.user.uid,
                email: authResult.user.email ?? "",
                displayName: authResult.user.displayName ?? googleResult.user.profile?.name ?? ""
            )
        } catch {
            throw AuthError.firebase(Self.message(for: error))
        }
    }

    private static func rootViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?.rootViewController
    }

    func signOut() {
        try? Auth.auth().signOut()
        currentUser = nil
    }

    /// Остаточне видалення акаунту — вимога Apple (App Store Guideline
    /// 5.1.1(v): будь-який застосунок, що дозволяє створити акаунт, має
    /// дозволяти видалити його з самого застосунку).
    ///
    /// Спершу видаляє користувача у Firebase Auth. Firebase іноді вимагає
    /// "свіжий" вхід перед видаленням (requiresRecentLogin) — у такому
    /// випадку просимо користувача вийти й зайти знову, а не намагаємось
    /// непомітно повторно авторизувати. Після успішного видалення чистимо
    /// всі локальні дані (UserDefaults застосунку + App Group для віджета),
    /// щоб на пристрої не лишилось жодного сліду акаунту.
    /// Чи треба спитати пароль перед видаленням (акаунт з поштою/паролем)
    var deletionNeedsPassword: Bool {
        guard let user = Auth.auth().currentUser else { return false }
        let providers = user.providerData.map(\.providerID)
        return providers.contains("password") && !providers.contains("apple.com")
    }

    /// Firebase дозволяє видалення лише після свіжого входу, тому спершу
    /// підтверджуємо вхід: пароль, Google або Apple (Face ID). Для Apple
    /// заодно відкликаємо токен (вимога Apple 5.1.1(v)).
    @MainActor
    func deleteAccount(password: String? = nil) async throws {
        guard let user = Auth.auth().currentUser else { return }
        let providers = user.providerData.map(\.providerID)
        do {
            if providers.contains("apple.com") {
                let (credential, rawNonce) = try await appleSignInCoordinator.performSignIn()
                guard let tokenData = credential.identityToken,
                      let token = String(data: tokenData, encoding: .utf8) else {
                    throw AuthError.firebase("Не вдалось підтвердити вхід через Apple. Спробуй ще раз.")
                }
                let oauth = OAuthProvider.appleCredential(withIDToken: token, rawNonce: rawNonce, fullName: nil)
                try await user.reauthenticate(with: oauth)
                if let codeData = credential.authorizationCode,
                   let code = String(data: codeData, encoding: .utf8) {
                    try? await Auth.auth().revokeToken(withAuthorizationCode: code)
                }
            } else if providers.contains("password"), let email = user.email {
                guard let password, !password.isEmpty else {
                    throw AuthError.firebase("Введи пароль, щоб підтвердити.")
                }
                let credential = EmailAuthProvider.credential(withEmail: email, password: password)
                try await user.reauthenticate(with: credential)
            } else if providers.contains("google.com") {
                guard let root = Self.rootViewController() else {
                    throw AuthError.firebase("Не вдалось відкрити вікно входу.")
                }
                let google = try await GIDSignIn.sharedInstance.signIn(withPresenting: root)
                guard let idToken = google.user.idToken?.tokenString else {
                    throw AuthError.firebase("Не вдалось отримати токен Google.")
                }
                let credential = GoogleAuthProvider.credential(withIDToken: idToken,
                                                               accessToken: google.user.accessToken.tokenString)
                try await user.reauthenticate(with: credential)
            }
            try await user.delete()
        } catch let error as ASAuthorizationError where error.code == .canceled {
            throw CancellationError()
        } catch let error as AuthError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            if (error as NSError).domain == "com.google.GIDSignIn", (error as NSError).code == GIDSignInError.canceled.rawValue {
                throw CancellationError()
            }
            throw AuthError.firebase(Self.message(for: error))
        }
        GIDSignIn.sharedInstance.signOut()
        Self.wipeAllLocalData()
        currentUser = nil
    }

    /// Прибирає геть усі локальні дані застосунку: прогрес, стрік, серця,
    /// підказки, аватарку, акцент озвучки, прапорець підписки — буквально
    /// все, що колись записав UserDefaults.standard (ключі динамічні —
    /// напр. CategoryProgressStore створює окремий ключ на кожну
    /// категорію, тож перелічувати їх поіменно нереально; натомість
    /// чистимо весь "домен" застосунку одним проходом). Також чистимо
    /// App Group, яким користується віджет домашнього екрана.
    private static func wipeAllLocalData() {
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys {
            defaults.removeObject(forKey: key)
        }
        if let widgetDefaults = UserDefaults(suiteName: WidgetWordsStore.appGroupId) {
            for key in widgetDefaults.dictionaryRepresentation().keys {
                widgetDefaults.removeObject(forKey: key)
            }
        }
    }

    private static func message(for error: Error) -> String {
        let nsError = error as NSError
        guard let code = AuthErrorCode(rawValue: nsError.code) else {
            return "Щось пішло не так. Спробуй ще раз."
        }
        switch code {
        case .emailAlreadyInUse:
            return "Акаунт з такою поштою вже існує."
        case .invalidEmail:
            return "Введи дійсну електронну пошту."
        case .weakPassword:
            return "Цей пароль занадто простий — вибери інший."
        case .wrongPassword, .userNotFound, .invalidCredential:
            return "Невірна пошта або пароль."
        case .networkError:
            return "Немає з'єднання з інтернетом."
        default:
            return "Щось пішло не так. Спробуй ще раз."
        }
    }
}
