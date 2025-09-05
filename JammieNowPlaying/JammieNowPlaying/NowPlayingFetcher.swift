import Foundation
import Combine
import Firebase
import FirebaseFirestore
import FirebaseAuth
import WidgetKit

struct NowPlaying: Codable, Equatable {
    let songName: String
    let artistName: String
    let albumArtURL: String?
}

struct FriendNowPlaying: Codable, Identifiable {
    let id: String
    let displayName: String
    let songName: String
    let artistName: String
    let albumArtURL: String
    let timestamp: Date?
}

class NowPlayingFetcher: ObservableObject {
    private var cancellables = Set<AnyCancellable>()
    private var refreshTimer: Timer?
    private var tokenSubscriber: AnyCancellable?

    @Published var hasInitialized: Bool = false
    @Published var friends: [Friend] = []
    @Published var currentSong: NowPlaying?
    @Published var followedFriends: [FriendNowPlaying] = []

    init() {
        initializeTokenObserver()
    }

    func refreshAccessTokenIfNeeded(completion: @escaping () -> Void) {
        OAuthManager.shared.refreshAccessTokenIfNeeded(completion: completion)
    }

    func startPeriodicRefresh(interval: TimeInterval = 15) {
        stopPeriodicRefresh()

        print("🔁 Starting periodic refresh every \(interval) seconds")
        refreshTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.fetchNowPlaying()
        }
    }

    func stopPeriodicRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = nil
        print("🛑 Background refresh timer stopped")
    }

    func loadFollowAndBlockStatus() {
        guard let user = Auth.auth().currentUser else { return }
        let db = Firestore.firestore()
        let userRef = db.collection("users").document(user.uid)

        userRef.getDocument { snapshot, error in
            if let data = snapshot?.data(),
               let following = data["following"] as? [String] {
                db.collection("nowPlaying")
                    .whereField(FieldPath.documentID(), in: following)
                    .getDocuments { snap, err in
                        if let documents = snap?.documents {
                            let friends = documents.compactMap {
                                try? $0.data(as: FriendNowPlaying.self)
                            }
                            DispatchQueue.main.async {
                                self.followedFriends = friends
                                print("✅ Friends now playing data loaded")
                            }
                        } else {
                            print("ℹ️ No following data found")
                        }
                    }
            }
        }
    }

    func fetchNowPlaying() {
        guard let token = OAuthManager.shared.accessToken else {
            print("❌ No access token — skipping now playing fetch")
            return
        }

        var request = URLRequest(url: URL(string: "https://api.spotify.com/v1/me/player/currently-playing")!)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        URLSession.shared.dataTaskPublisher(for: request)
            .print("📡 Spotify API request result")
            .tryMap { result -> NowPlaying in
                guard let httpResponse = result.response as? HTTPURLResponse,
                      httpResponse.statusCode == 200 else {
                    throw URLError(.badServerResponse)
                }

                let json = try JSONSerialization.jsonObject(with: result.data, options: []) as? [String: Any]
                print("🎧 Raw JSON from Spotify:", json ?? "nil")
                guard let item = json?["item"] as? [String: Any],
                      let name = item["name"] as? String,
                      let artists = item["artists"] as? [[String: Any]],
                      let artist = artists.first?["name"] as? String,
                      let album = item["album"] as? [String: Any],
                      let images = album["images"] as? [[String: Any]],
                      let albumArt = images.first?["url"] as? String else {
                    throw URLError(.cannotParseResponse)
                }

                return NowPlaying(songName: name, artistName: artist, albumArtURL: albumArt)
            }
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { completion in
                if case let .failure(error) = completion {
                    print("❌ Error fetching song: \(error)")
                }
            }, receiveValue: { [weak self] nowPlaying in
                self?.currentSong = nowPlaying

                let sharedDefaults = UserDefaults(suiteName: "group.com.viquartucci.JammieNowPlaying")
                sharedDefaults?.set(nowPlaying.songName, forKey: "trackName")
                sharedDefaults?.set(nowPlaying.artistName, forKey: "artistName")
                sharedDefaults?.set(nowPlaying.albumArtURL ?? "", forKey: "albumArtURL")
                WidgetCenter.shared.reloadAllTimelines()
                print("✅ Widget updated")

                let shouldShare = UserDefaults.standard.bool(forKey: "shareNowPlaying")
                guard shouldShare else {
                    print("🔒 User has disabled sharing now playing")
                    return
                }

                guard let user = Auth.auth().currentUser else {
                    print("❌ No Firebase user logged in")
                    return
                }

                let db = Firestore.firestore()
                let userProfile = UserProfile(id: user.uid, displayName: user.displayName ?? "Anonymous")

                let userRef = db.collection("users").document(user.uid)
                userRef.setData([
                    "id": userProfile.id,
                    "displayName": userProfile.displayName
                ], merge: true)

                let friendNowPlaying: [String: Any] = [
                    "id": user.uid,
                    "displayName": user.displayName ?? "Anonymous",
                    "songName": nowPlaying.songName,
                    "artistName": nowPlaying.artistName,
                    "albumArtURL": nowPlaying.albumArtURL ?? "",
                    "timestamp": FieldValue.serverTimestamp()
                ]

                db.collection("nowPlaying").document(user.uid).setData(friendNowPlaying, merge: true) { error in
                    if let error = error {
                        print("❌ Failed to share now playing: \(error.localizedDescription)")
                    } else {
                        print("✅ Shared now playing to Firestore with timestamp")
                    }
                }
            })
            .store(in: &cancellables)
    }

    // MARK: - Token Observer Setup
    private func initializeTokenObserver() {
        tokenSubscriber = OAuthManager.shared.$accessToken
            .receive(on: DispatchQueue.main)
            .sink { [weak self] token in
                guard let token = token else {
                    print("🛑 accessToken is nil — fetchNowPlaying() skipped")
                    return
                }
                print("🔑 Token received — triggering fetchNowPlaying()")
                self?.fetchNowPlaying()
            }
    }
}
