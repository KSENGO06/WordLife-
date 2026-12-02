import Foundation
import AuthenticationServices
import CryptoKit
import UIKit

/// ASAuthorizationController працює через делегати (callback), а не
/// async/await — цей клас загортає один виклик "Sign in with Apple" в
/// один async метод, щоб AuthManager міг просто await-нути результат,
/// так само, як інші способи входу.
///
/// nonce (випадковий рядок + його SHA-256 хеш) — рекомендована Apple і
/// Firebase практика проти replay-атак: хешований nonce йде в запит до
/// Apple, а "сирий" — разом з токеном у Firebase, яка сама звіряє, що
/// токен виданий саме на цей запит.
final class AppleSignInCoordinator: NSObject {
    private var continuation: CheckedContinuation<(credential: ASAuthorizationAppleIDCredential, rawNonce: String), Error>?
    private var currentNonce: String?

    func performSignIn() async throws -> (credential: ASAuthorizationAppleIDCredential, rawNonce: String) {
        let nonce = Self.randomNonceString()
        currentNonce = nonce

        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = Self.sha256(nonce)

        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            controller.performRequests()
        }
    }

    private static func randomNonceString(length: Int = 32) -> String {
        var randomBytes = [UInt8](repeating: 0, count: length)
        let status = SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes)
        precondition(status == errSecSuccess, "Unable to generate secure nonce: \(status)")
        let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        return String(randomBytes.map { charset[Int($0) % charset.count] })
    }

    private static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8)).compactMap { String(format: "%02x", $0) }.joined()
    }
}

extension AppleSignInCoordinator: ASAuthorizationControllerDelegate {
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let nonce = currentNonce else {
            continuation?.resume(throwing: AuthError.firebase("Щось пішло не так зі входом через Apple."))
            continuation = nil
            return
        }
        continuation?.resume(returning: (credential, nonce))
        continuation = nil
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        continuation?.resume(throwing: error)
        continuation = nil
    }
}

extension AppleSignInCoordinator: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }
}
