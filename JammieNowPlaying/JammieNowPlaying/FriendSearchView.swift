import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct FriendSearchView: View {
    @State private var searchText = ""
    @State private var results: [UserProfile] = []
    @State private var followed: [String] = []
    @State private var blocked: [String] = []
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            VStack {
                TextField("Search friends by name", text: $searchText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()

                Button("Search") {
                    searchUsers()
                }

                List(results) { user in
                    HStack {
                        Text(user.displayName)
                        Spacer()
                        
                        if followed.contains(user.id) {
                            Button("Unfollow") {
                                unfollow(user: user)
                            }
                            .buttonStyle(.bordered)
                        } else {
                            if followed.contains(user.id) {
                                Button("Unfollow") {
                                    unfollow(user: user)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.red)
                            } else {
                                Button("Follow") {
                                    follow(user: user)
                                }
                                .buttonStyle(.bordered)
                            }
                        }

                        Button("Block") {
                            block(user: user)
                        }
                        .buttonStyle(.bordered)
                        .tint(.red)
                    }
                }
            }
            .navigationTitle("Find Friends")
            .onAppear {
                guard let currentUserID = Auth.auth().currentUser?.uid else { return }
                let db = Firestore.firestore()
                db.collection("users").document(currentUserID).getDocument { snapshot, error in
                    if let data = snapshot?.data(),
                       let following = data["following"] as? [String] {
                        self.followed = following
                        print("✅ Loaded followed list: \(following)")
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
    }

    func searchUsers() {
        let db = Firestore.firestore()
        db.collection("users")
            .whereField("displayName", isGreaterThanOrEqualTo: searchText)
            .whereField("displayName", isLessThan: searchText + "z")
            .getDocuments { snapshot, error in
                if let documents = snapshot?.documents {
                    let currentUserID = Auth.auth().currentUser?.uid
                    self.results = documents
                        .compactMap { try? $0.data(as: UserProfile.self) }
                        .filter { $0.id != currentUserID }
                }
            }
    }

    func follow(user: UserProfile) {
        guard let currentUser = Auth.auth().currentUser else { return }
        let db = Firestore.firestore()
        
        db.collection("users").document(currentUser.uid).updateData([
            "following": FieldValue.arrayUnion([user.id])
        ]) { error in
            if let error = error {
                print("❌ Failed to follow user: \(error.localizedDescription)")
            } else {
                print("✅ Followed user: \(user.displayName)")
                followed.append(user.id)
            }
        }
    }
    func unfollow(user: UserProfile) {
        guard let currentUser = Auth.auth().currentUser else { return }
        let db = Firestore.firestore()
        db.collection("users").document(currentUser.uid).updateData([
            "following": FieldValue.arrayRemove([user.id])
        ]) { error in
            if let error = error {
                print("❌ Failed to unfollow: \(error.localizedDescription)")
            } else {
                print("✅ Unfollowed \(user.displayName)")
                self.followed.removeAll { $0 == user.id }
            }
        }
    }

    func block(user: UserProfile) {
        guard let currentUser = Auth.auth().currentUser else { return }
        let db = Firestore.firestore()
        
        db.collection("users").document(currentUser.uid).updateData([
            "blocked": FieldValue.arrayUnion([user.id]),
            "following": FieldValue.arrayRemove([user.id]) // Ensure they are unfollowed
        ]) { error in
            if let error = error {
                print("❌ Failed to block user: \(error.localizedDescription)")
            } else {
                print("✅ Blocked \(user.displayName)")
                self.followed.removeAll { $0 == user.id }
            }
        }
    }
}


