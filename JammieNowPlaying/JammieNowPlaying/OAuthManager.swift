import Foundation
import UIKit
import CommonCrypto
import FirebaseAuth

extension Notification.Name {
    static let didLoginToSpotify = Notification.Name("didLoginToSpotify")
}

// MARK: - OAuthManager: Handles Spotify OAuth PKCE Flow
class OAuthManager: ObservableObject {
    static let shared = OAuthManager()

    // MARK: - Init: Load tokens from Keychain
    private init() {
        if let token = KeychainManager.load(for: "spotify_access_token") {
            self.accessToken = token
            print("🔑 Loaded access token from Keychain")
        }

        if let refresh = KeychainManager.load(for: "spotify_refresh_token") {
            self.refreshToken = refresh
            print("🔁 Loaded refresh token from Keychain")
        }

        if let expirationString = KeychainManager.load(for: "spotify_token_expiration"),
           let timestamp = TimeInterval(expirationString) {
            self.tokenExpirationDate = Date(timeIntervalSince1970: timestamp)
            print("🕒 Loaded expiration date from Keychain: \(self.tokenExpirationDate!)")
        }

        print("🔐 OAuthManager initialized with stored tokens")
    }

    @Published var accessToken: String? {
        didSet {
            if let token = accessToken {
                KeychainManager.save(token, for: "spotify_access_token")
            } else {
                KeychainManager.delete(for: "spotify_access_token")
            }
        }
    }

    @Published var tokenExpirationDate: Date? {
        didSet {
            if let expiration = tokenExpirationDate {
                let timestamp = expiration.timeIntervalSince1970
                KeychainManager.save(String(timestamp), for: "spotify_token_expiration")
            } else {
                KeychainManager.delete(for: "spotify_token_expiration")
            }
        }
    }

    var refreshToken: String? {
        didSet {
            if let token = refreshToken {
                KeychainManager.save(token, for: "spotify_refresh_token")
            } else {
                KeychainManager.delete(for: "spotify_refresh_token")
            }
        }
    }

    // MARK: - Spotify OAuth Settings
    private let clientID = "95f4091f735b454986a200ef9ef87e0c"
    private let redirectURI = "spotify-now-widget://callback"
    private let scope = "user-read-currently-playing user-read-playback-state"
    private let clientSecret = "73383cb09ee049e89be4ebe7fd7de0e0"

    // MARK: - PKCE Verifier Storage
    private static var sharedCodeVerifier: String?
    private var codeVerifier: String? {
        get { Self.sharedCodeVerifier }
        set { Self.sharedCodeVerifier = newValue }
    }

    // MARK: - Public Auth State
    var isAuthenticated: Bool {
        accessToken != nil
    }

    // MARK: - Start Auth if Needed
    func startAuthFlowIfNeeded() {
        if accessToken == nil {
            print("🔓 No access token, starting Spotify login")
            startAuthentication()
        } else {
            print("✅ Access token already available — skipping login")
        }
    }

    // MARK: - Resets Token
    func resetTokens() {
        accessToken = nil
        refreshToken = nil
        tokenExpirationDate = nil

        KeychainManager.delete(for: "spotify_access_token")
        KeychainManager.delete(for: "spotify_refresh_token")
        KeychainManager.delete(for: "spotify_token_expiration")

        print("🧼 Tokens reset and removed from Keychain")
    }

    // MARK: - Start OAuth Flow
    func startAuthentication() {
        guard Auth.auth().currentUser != nil else {
            print("🚫 Spotify login blocked — no Firebase user")
            return
        }

        if accessToken != nil,
           let expiration = tokenExpirationDate,
           expiration > Date() {
            print("🔁 Skipping auth — valid token already exists")
            return
        }

        codeVerifier = generateCodeVerifier()
        guard let codeVerifier = codeVerifier else { return }
        let codeChallenge = generateCodeChallenge(from: codeVerifier)

        var components = URLComponents(string: "https://accounts.spotify.com/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "scope", value: scope),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: codeChallenge)
        ]

        if let url = components.url {
            UIApplication.shared.open(url)
        }
    }

    // MARK: - Handle Redirect
    func handleRedirect(url: URL) {
        print("📥 Handling redirect: \(url.absoluteString)")

        guard let code = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "code" })?.value else {
            print("⚠️ No authorization code found")
            return
        }

        print("🔑 Authorization code: \(code)")
        exchangeCodeForToken(code: code)
    }

    // MARK: - Exchange Code for Token
    func exchangeCodeForToken(code: String) {
        guard let codeVerifier = codeVerifier else {
            print("⚠️ Missing code verifier")
            return
        }

        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        let bodyParams = [
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": redirectURI,
            "client_id": clientID,
            "code_verifier": codeVerifier
        ]
        request.httpBody = bodyParams
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
            .joined(separator: "&")
            .data(using: .utf8)
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        URLSession.shared.dataTask(with: request) { data, response, error in
            guard let data = data else {
                print("⚠️ No data in response")
                if let error = error {
                    print("Error: \(error.localizedDescription)")
                }
                return
            }

            if let response = response as? HTTPURLResponse {
                print("🌐 HTTP Status: \(response.statusCode)")
            }

            if let jsonString = String(data: data, encoding: .utf8) {
                print("📦 Raw response: \(jsonString)")
            }

            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let accessToken = json["access_token"] as? String else {
                print("⚠️ Failed to parse JSON or find access_token")
                return
            }

            DispatchQueue.main.async {
                self.accessToken = accessToken
                print("✅ Access token obtained: \(accessToken)")

                if let expiresIn = json["expires_in"] as? Double {
                    let expirationDate = Date().addingTimeInterval(expiresIn)
                    self.tokenExpirationDate = expirationDate
                    print("🕒 Token expires at: \(expirationDate)")
                }

                if let refreshToken = json["refresh_token"] as? String {
                    self.refreshToken = refreshToken
                    print("🔁 Refresh token saved: \(refreshToken)")
                } else {
                    print("⚠️ No refresh token returned")
                }

                NotificationCenter.default.post(name: .didLoginToSpotify, object: nil)

                // ✅ Trigger fetch after login
                NowPlayingFetcher().fetchNowPlaying()
            }
        }.resume()
    }

    // MARK: - Token Refresh
    func refreshAccessTokenIfNeeded(completion: @escaping () -> Void) {
        if let expirationDate = self.tokenExpirationDate, expirationDate > Date() {
            print("🔄 Token is still valid.")
            completion()
            return
        }

        guard let refreshToken = self.refreshToken else {
            print("❌ No refresh token available.")
            completion()
            return
        }

        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"

        let bodyString = "grant_type=refresh_token&refresh_token=\(refreshToken)&client_id=\(clientID)&client_secret=\(clientSecret)"
        request.httpBody = bodyString.data(using: .utf8)
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        URLSession.shared.dataTask(with: request) { data, response, error in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let accessToken = json["access_token"] as? String else {
                print("❌ Failed to refresh token: \(error?.localizedDescription ?? "Unknown error")")
                DispatchQueue.main.async { completion() }
                return
            }

            DispatchQueue.main.async {
                self.accessToken = accessToken
                if let expiresIn = json["expires_in"] as? TimeInterval {
                    self.tokenExpirationDate = Date().addingTimeInterval(expiresIn)
                }

                print("✅ Refreshed access token.")
                completion()
            }
        }.resume()
    }

    // MARK: - PKCE Helpers
    private func generateCodeVerifier() -> String {
        let characters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~"
        return String((0..<128).compactMap { _ in characters.randomElement() })
    }

    private func generateCodeChallenge(from verifier: String) -> String {
        guard let data = verifier.data(using: .ascii) else { return "" }

        var hash = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes {
            _ = CC_SHA256($0.baseAddress, CC_LONG(data.count), &hash)
        }

        let base64 = Data(hash).base64EncodedString()
        return base64
            .trimmingCharacters(in: CharacterSet(charactersIn: "="))
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
    }
}
