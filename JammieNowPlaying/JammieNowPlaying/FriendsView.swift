import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct Friend: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var isFollowed: Bool
    var isBlocked: Bool
    var songName: String
    var albumArtURL: String?
    var lastUpdated: Date?
}

struct FriendsView: View {
    @State private var friends: [Friend] = []
    private let storageKey = "savedFriends"
    @State private var blocked: [String] = []
    @State private var lastUpdated: Date? = nil
    
    private let db = Firestore.firestore()
    private var sortedFriends: [Friend] {
        friends
            .filter { !blocked.contains($0.name) }
            .sorted {
                if $0.isFollowed != $1.isFollowed {
                    return $0.isFollowed
                }
                return $0.name < $1.name
            }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if let lastUpdated = lastUpdated {
                    Text("Last updated: \(lastUpdated.formatted(.dateTime.hour().minute()))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                        .padding(.top)
                }

                List(sortedFriends) { friend in
                    HStack(alignment: .top) {
                        if let urlString = friend.albumArtURL,
                           let url = URL(string: urlString) {
                            AsyncImage(url: url) { image in
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                            } placeholder: {
                                ProgressView()
                            }
                            .frame(width: 50, height: 50)
                            .cornerRadius(6)
                        } else {
                            Rectangle()
                                .fill(Color.gray.opacity(0.3))
                                .frame(width: 50, height: 50)
                                .cornerRadius(6)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(friend.name)
                                .font(.headline)
                            Text(friend.songName)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            if let updated = friend.lastUpdated {
                                Text("Last updated: \(timeAgo(from: updated))")
                                    .font(.caption2)
                                    .foregroundColor(.gray)
                            }
                        }

                        Spacer()

                        if let index = friends.firstIndex(where: { $0.id == friend.id }) {
                            if blocked.contains(friend.name) {
                                Button("Unblock") {
                                    guard let currentUserID = Auth.auth().currentUser?.uid else { return }

                                    blocked.removeAll { $0 == friend.name }
                                    saveBlocked()

                                    db.collection("users").document(currentUserID).updateData([
                                        "blocked": blocked
                                    ]) { error in
                                        if let error = error {
                                            print("❌ Failed to update blocked list: \(error.localizedDescription)")
                                        } else {
                                            print("✅ Blocked list updated in Firestore")
                                        }
                                    }

                                    updateBlockedList(friendName: friend.name, isBlocked: false)
                                }
                                .buttonStyle(.bordered)
                                .tint(.green)
                            } else {
                                Button(friends[index].isFollowed ? "Unfollow" : "Follow") {
                                    friends[index].isFollowed.toggle()
                                    saveFriends()
                                    updateFollowingList(friendName: friend.name, isFollowing: friends[index].isFollowed)
                                }
                                .buttonStyle(.bordered)

                                Button("Block") {
                                    guard let currentUserID = Auth.auth().currentUser?.uid else { return }

                                    blocked.append(friend.name)
                                    friends[index].isFollowed = false
                                    saveFriends()
                                    saveBlocked()

                                    db.collection("users").document(currentUserID).updateData([
                                        "blocked": blocked
                                    ]) { error in
                                        if let error = error {
                                            print("❌ Failed to update blocked list: \(error.localizedDescription)")
                                        } else {
                                            print("✅ Blocked list updated in Firestore")
                                        }
                                    }

                                    updateBlockedList(friendName: friend.name, isBlocked: true)
                                    updateFollowingList(friendName: friend.name, isFollowing: false)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.red)
                            }
                        }
                    }
                    .padding(.vertical, 6)
                }
                .refreshable {
                    loadFriendsNowPlaying()
                }
            }
            .navigationTitle("Friends")
            .onAppear {
                loadNowPlaying()
                loadFriendsNowPlaying()
                loadBlockedUsersFromFirestore()
            }
        }
    }

    // All helper functions below (unchanged)...
    // [ loadFriendsNowPlaying, loadNowPlaying, saveFriends, saveBlocked,
    //   timeAgo, loadBlockedUsersFromFirestore, updateFollowingList, updateBlockedList ]

    func loadFriendsNowPlaying() {
        guard let user = Auth.auth().currentUser else {
            print("❌ Not signed in")
            return
        }

        db.collection("users").document(user.uid).getDocument { snapshot, error in
            if let error = error {
                print("❌ Failed to fetch user data: \(error.localizedDescription)")
                return
            }

            guard let data = snapshot?.data(),
                  let following = data["following"] as? [String] else {
                print("ℹ️ No following data found")
                return
            }

            db.collection("nowPlaying").getDocuments { snapshot, error in
                if let error = error {
                    print("❌ Failed to load now playing data: \(error.localizedDescription)")
                    return
                }

                guard let documents = snapshot?.documents else {
                    print("ℹ️ No now playing documents found")
                    return
                }

                let matchedFriends = documents.compactMap { doc -> Friend? in
                    guard following.contains(doc.documentID) else { return nil }

                    let data = doc.data()
                    let displayName = data["displayName"] as? String ?? "Unknown"
                    let songName = data["songName"] as? String ?? "Unknown song"
                    let artistName = data["artistName"] as? String ?? "Unknown artist"
                    let albumArtURL = data["albumArtURL"] as? String

                    return Friend(
                        id: doc.documentID, // or convert if doc.documentID is a UUID string
                        name: displayName,
                        isFollowed: following.contains(doc.documentID),
                        isBlocked: blocked.contains(doc.documentID),
                        songName: "\(songName) – \(artistName)",
                        albumArtURL: albumArtURL
                    )
                }

                DispatchQueue.main.async {
                    self.friends = matchedFriends
                    self.lastUpdated = Date()
                }
            }
        }
    }
    private func loadNowPlaying() {
        let db = Firestore.firestore()

        db.collection("nowPlaying").getDocuments { snapshot, error in
            if let error = error {
                print("⚠️ Failed to load now playing data: \(error.localizedDescription)")
                return
            }

            guard let documents = snapshot?.documents else {
                print("⚠️ No now playing data found")
                return
            }

            for doc in documents {
                let data = doc.data()
                let userID = doc.documentID
                let trackName = data["trackName"] as? String ?? "Unknown song"
                let artistName = data["artistName"] as? String ?? "Unknown artist"
                let albumArtURL = data["albumArtURL"] as? String

                if let index = friends.firstIndex(where: { $0.name == userID }) {
                    friends[index].songName = "\(trackName) by \(artistName)"
                    friends[index].albumArtURL = albumArtURL
                } else {
                    let newFriend = Friend(
                        id: userID,
                        name: userID,
                        isFollowed: false,
                        isBlocked: false,
                        songName: "\(trackName) by \(artistName)",
                        albumArtURL: albumArtURL
                    )
                    friends.append(newFriend)
                }
            }

            saveFriends()
            print("✅ Friends now playing data loaded")
        }
    }
    
    
    private func saveFriends() {
        if let data = try? JSONEncoder().encode(friends) {
            UserDefaults.standard.set(data, forKey: "savedFriends")
            print("✅ Friends saved locally")
        }

        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        let following = friends.filter { $0.isFollowed && !blocked.contains($0.name) }.map { $0.name }

        db.collection("users").document(userID).setData([
            "following": following
        ], merge: true) { error in
            if let error = error {
                print("❌ Failed to update following list in Firestore: \(error)")
            } else {
                print("✅ Following list updated in Firestore: \(following)")
            }
        }
    }
    private func saveBlocked() {
        UserDefaults.standard.set(blocked, forKey: "blockedUsers")
        print("✅ Blocked users saved locally: \(blocked)")

        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        db.collection("users").document(userID).setData([
            "blocked": blocked
        ], merge: true) { error in
            if let error = error {
                print("❌ Failed to update blocked list in Firestore: \(error)")
            } else {
                print("✅ Blocked list updated in Firestore: \(blocked)")
            }
        }
    }
    
    private func timeAgo(from date: Date?) -> String {
        guard let date = date else { return "" }

        let interval = Date().timeIntervalSince(date)
        let minutes = Int(interval / 60)

        switch minutes {
        case 0:
            return "Just now"
        case 1..<60:
            return "\(minutes) min ago"
        case 60..<120:
            return "1 hour ago"
        default:
            let hours = minutes / 60
            return "\(hours) hours ago"
        }
    }
    
    private func loadBlockedUsersFromFirestore() {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }

        let db = Firestore.firestore()
        db.collection("users").document(currentUserID).getDocument { snapshot, error in
            if let error = error {
                print("❌ Failed to load blocked users from Firestore: \(error)")
                return
            }

            if let data = snapshot?.data(),
               let blockedList = data["blocked"] as? [String] {
                DispatchQueue.main.async {
                    self.blocked = blockedList
                    print("✅ Blocked users loaded from Firestore: \(blockedList)")
                }
            } else {
                print("ℹ️ No blocked list found in Firestore")
            }
        }
    }
    func updateFollowingList(friendName: String, isFollowing: Bool) {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()
        let userRef = db.collection("users").document(userID)

        userRef.getDocument { snapshot, error in
            guard let data = snapshot?.data() else { return }
            var following = data["following"] as? [String] ?? []

            if isFollowing {
                if !following.contains(friendName) {
                    following.append(friendName)
                }
            } else {
                following.removeAll { $0 == friendName }
            }

            userRef.setData(["following": following], merge: true) { error in
                if let error = error {
                    print("❌ Failed to update following: \(error)")
                } else {
                    print("✅ Updated following list: \(following)")
                }
            }
        }
    }
    func updateBlockedList(friendName: String, isBlocked: Bool) {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()
        let userRef = db.collection("users").document(userID)

        userRef.getDocument { snapshot, error in
            guard let data = snapshot?.data() else { return }
            var blocked = data["blocked"] as? [String] ?? []

            if isBlocked {
                if !blocked.contains(friendName) {
                    blocked.append(friendName)
                }
            } else {
                blocked.removeAll { $0 == friendName }
            }

            userRef.setData(["blocked": blocked], merge: true) { error in
                if let error = error {
                    print("❌ Failed to update blocked list: \(error)")
                } else {
                    print("✅ Updated blocked list: \(blocked)")
                }
            }
        }
    }
}
