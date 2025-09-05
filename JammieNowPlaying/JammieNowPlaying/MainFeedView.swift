import SwiftUI
import FirebaseAuth

// MARK: - Placeholder Model for Demo Cards
struct DemoFriendActivity: Identifiable {
    let id = UUID()
    let username: String
    let song: String
    let artist: String
    let date: Date
    let emoji: String
}


struct MainFeedView: View {
    @ObservedObject private var nowPlayingFetcher = NowPlayingFetcher()

    let demoCards: [DemoFriendActivity] = [
        DemoFriendActivity(username: "coolmusicfan", song: "Blinding Lights", artist: "The Weeknd", date: Date().addingTimeInterval(-60), emoji: "🕶️"),
        DemoFriendActivity(username: "lofi_queen", song: "Snowman", artist: "Sia", date: Date().addingTimeInterval(-5*60), emoji: "🌸"),
        DemoFriendActivity(username: "jazzlover24", song: "So What", artist: "Miles Davis", date: Date().addingTimeInterval(-12*60), emoji: "🎷"),
        DemoFriendActivity(username: "electroboi", song: "Midnight Hour", artist: "Skrillex", date: Date().addingTimeInterval(-16*60), emoji: "⚡️"),
        DemoFriendActivity(username: "vinylvibe", song: "Dreams", artist: "Fleetwood Mac", date: Date().addingTimeInterval(-20*60), emoji: "📀"),
        DemoFriendActivity(username: "kpopjunkie", song: "Butter", artist: "BTS", date: Date().addingTimeInterval(-27*60), emoji: "🧈"),
        DemoFriendActivity(username: "metalhead42", song: "Enter Sandman", artist: "Metallica", date: Date().addingTimeInterval(-32*60), emoji: "🤘"),
        DemoFriendActivity(username: "piano_pure", song: "River Flows In You", artist: "Yiruma", date: Date().addingTimeInterval(-36*60), emoji: "🎹"),
        DemoFriendActivity(username: "discoqueen", song: "Le Freak", artist: "Chic", date: Date().addingTimeInterval(-40*60), emoji: "💃"),
        DemoFriendActivity(username: "rapgod95", song: "Godzilla", artist: "Eminem", date: Date().addingTimeInterval(-45*60), emoji: "🐉"),
        DemoFriendActivity(username: "folkfella", song: "Ho Hey", artist: "The Lumineers", date: Date().addingTimeInterval(-60*60), emoji: "🪕"),
        DemoFriendActivity(username: "dreampopgirl", song: "Space Song", artist: "Beach House", date: Date().addingTimeInterval(-75*60), emoji: "🌌"),
        DemoFriendActivity(username: "classicrocks", song: "Bohemian Rhapsody", artist: "Queen", date: Date().addingTimeInterval(-120*60), emoji: "👑"),
        DemoFriendActivity(username: "chillvibesonly", song: "Weightless", artist: "Marconi Union", date: Date().addingTimeInterval(-130*60), emoji: "🧘‍♂️"),
        DemoFriendActivity(username: "trapstar77", song: "SICKO MODE", artist: "Travis Scott", date: Date().addingTimeInterval(-140*60), emoji: "🔥"),
        DemoFriendActivity(username: "rnbdiva", song: "We Belong Together", artist: "Mariah Carey", date: Date().addingTimeInterval(-180*60), emoji: "💋"),
        DemoFriendActivity(username: "indielover", song: "Electric Feel", artist: "MGMT", date: Date().addingTimeInterval(-190*60), emoji: "✨"),
        DemoFriendActivity(username: "altking", song: "Creep", artist: "Radiohead", date: Date().addingTimeInterval(-240*60), emoji: "👽")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack {
                    Image("Logo")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 36)
                    Spacer()
                    Button(action: {
                        nowPlayingFetcher.fetchNowPlaying()
                    }) {
                        Image(systemName: "arrow.clockwise.circle.fill")
                            .font(.title2)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 12)

                // Now Playing Card
                Group {
                    if let current = nowPlayingFetcher.currentSong {
                        HStack(spacing: 12) {
                            Text("🎧")
                                .font(.system(size: 36))
                            VStack(alignment: .leading, spacing: 4) {
                                Text("You").font(.subheadline)
                                Text(current.songName).font(.headline)
                                Text(current.artistName)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if let urlString = current.albumArtURL,
                               let url = URL(string: urlString) {
                                AsyncImage(url: url) { image in
                                    image.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    Color.gray.opacity(0.2)
                                }
                                .frame(width: 50, height: 50)
                                .cornerRadius(6)
                            }
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        .padding(.horizontal)
                        .transition(.opacity.combined(with: .slide))
                        .animation(.easeInOut, value: current.songName)
                    } else {
                        HStack(spacing: 12) {
                            Text("😴").font(.system(size: 36))
                            VStack(alignment: .leading, spacing: 4) {
                                Text("You're not listening to anything").font(.headline)
                                Text("Play a song on Spotify to see it here.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }
                }

                // Demo Feed
                ForEach(demoCards) { card in
                    DemoCardView(card: card)
                }

                // Friends or Empty
                if nowPlayingFetcher.friends.isEmpty {
                    VStack(alignment: .center, spacing: 12) {
                        Text("📭 No friend activity")
                            .font(.headline)
                        Text("You’re not following anyone who is sharing music right now.\nTry searching for friends or inviting them to join!")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                } else {
                    FriendsActivityView(friends: nowPlayingFetcher.friends)
                }
            }
            .padding(.bottom, 60)
            .onAppear {
                guard !nowPlayingFetcher.hasInitialized else { return }
                nowPlayingFetcher.hasInitialized = true
                if OAuthManager.shared.accessToken == nil {
                    print("🔓 No access token, starting Spotify login")
                    OAuthManager.shared.startAuthentication()
                } else {
                    nowPlayingFetcher.refreshAccessTokenIfNeeded {
                        nowPlayingFetcher.fetchNowPlaying()
                        nowPlayingFetcher.loadFollowAndBlockStatus()
                        nowPlayingFetcher.startPeriodicRefresh(interval: 15)
                    }
                }
            }
            .onDisappear {
                nowPlayingFetcher.stopPeriodicRefresh()
            }
        }
    }
}

// MARK: - Demo Card View
struct DemoCardView: View {
    let card: DemoFriendActivity
    @State private var isLiked = false
    @State private var isSaved = false
    @State private var isCommented = false
    @State private var isShared = false
    @State private var hasAppeared = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(card.emoji)
                .font(.system(size: 32))
                .frame(width: 48, height: 48)
                .background(Color.gray.opacity(0.15))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 6) {
                Text(card.username)
                    .font(.headline)
                Text("\(card.song) • \(card.artist)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text(card.date.timeAgoDisplay())
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            Spacer()

            VStack(spacing: 8) {
                Button(action: { withAnimation { isLiked.toggle() } }) {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .foregroundColor(isLiked ? .red : .primary)
                }
                Button(action: { withAnimation { isShared.toggle() } }) {
                    Image(systemName: isShared ? "arrowshape.turn.up.forward.fill" : "arrowshape.turn.up.forward")
                        .foregroundColor(isShared ? .blue : .primary)
                }
                Button(action: { withAnimation { isCommented.toggle() } }) {
                    Image(systemName: isCommented ? "bubble.left.fill" : "bubble.left")
                        .foregroundColor(isCommented ? .purple : .primary)
                }
                Button(action: { withAnimation { isSaved.toggle() } }) {
                    Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                        .foregroundColor(isSaved ? .yellow : .primary)
                }
            }
            .font(.system(size: 16))
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
        .opacity(hasAppeared ? 1 : 0)
        .offset(y: hasAppeared ? 0 : 20)
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                hasAppeared = true
            }
        }
    }
}
