import UIKit
import FirebaseCore

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        FirebaseApp.configure()
        _ = OAuthManager.shared  // 🔑 Force init to trigger Keychain load
        print("✅ AppDelegate: FirebaseApp configured")
        return true
    }

    func application(_ app: UIApplication,
                     open url: URL,
                     options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
        print("📥 AppDelegate received URL: \(url.absoluteString)")
        OAuthManager.shared.handleRedirect(url: url)
        return true
    }
}
