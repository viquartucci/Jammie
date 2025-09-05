import SwiftUI
import Firebase
import FirebaseAuth

@main
struct JammieNowPlayingApp: App {
    @State private var authListenerHandle: AuthStateDidChangeListenerHandle?
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    @State private var isAuthenticated: Bool = false
    @State private var authChecked = false
    
    @StateObject private var oauthManager = OAuthManager.shared
    @StateObject private var nowPlayingFetcher = NowPlayingFetcher()

    var body: some Scene {
        WindowGroup {
            Group {
                if !authChecked {
                    ProgressView("Checking authentication...")
                } else if isAuthenticated {
                    if oauthManager.accessToken != nil {
                        // ✅ User is authenticated and Spotify token is available
                        MainTabView(isAuthenticated: $isAuthenticated)
                            .environmentObject(nowPlayingFetcher)
                    } else {
                        // ⏳ Still waiting for Spotify login — show loading screen or handle login
                        ProgressView("Connecting to Spotify...")
                            .onAppear {
                                oauthManager.startAuthFlowIfNeeded()
                            }
                    }
                } else {
                    LoginView(isAuthenticated: $isAuthenticated)
                }
            }
            .onAppear {
                authListenerHandle = Auth.auth().addStateDidChangeListener { _, user in
                    self.isAuthenticated = user != nil
                    self.authChecked = true
                    print("✅ Auth state checked — User isAuthenticated: \(self.isAuthenticated)")
                }
            }
            .onOpenURL { url in
                print("📥 SwiftUI onOpenURL received: \(url.absoluteString)")
                OAuthManager.shared.handleRedirect(url: url)
            }
            .onDisappear {
                if let handle = authListenerHandle {
                    Auth.auth().removeStateDidChangeListener(handle)
                    print("🧹 Removed auth state listener")
                }
            }
        }
    }
}
