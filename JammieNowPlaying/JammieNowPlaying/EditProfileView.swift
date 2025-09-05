import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss

    @State private var displayName: String = ""
    @State private var photoURL: String = ""
    @State private var isSaving = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Display Name")) {
                    TextField("Enter your name", text: $displayName)
                        .autocapitalization(.words)
                }

                Section(header: Text("Profile Picture URL")) {
                    TextField("Paste image URL", text: $photoURL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                }

                Section {
                    Button(action: saveProfile) {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Save Changes")
                        }
                    }
                    .disabled(isSaving || displayName.isEmpty)
                }
            }
            .navigationTitle("Edit Profile")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                loadCurrentUser()
            }
        }
    }

    private func loadCurrentUser() {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()
        db.collection("users").document(userID).getDocument { snapshot, error in
            if let data = snapshot?.data() {
                displayName = data["displayName"] as? String ?? ""
                photoURL = data["photoURL"] as? String ?? ""
                print("✅ Loaded profile for edit")
            }
        }
    }

    private func saveProfile() {
        guard let user = Auth.auth().currentUser else { return }

        let db = Firestore.firestore()
        let userRef = db.collection("users").document(user.uid)

        let updatedData: [String: Any] = [
            "displayName": displayName,
            "photoURL": photoURL
        ]

        // ✅ 1. Save to your own profile
        userRef.setData(updatedData, merge: true) { error in
            if let error = error {
                print("❌ Failed to save profile: \(error)")
            } else {
                print("✅ Profile updated")

                // ✅ 2. Now sync your info to friends' chat threads
                userRef.getDocument { snapshot, error in
                    guard let data = snapshot?.data(),
                          let friends = data["following"] as? [String] else {
                        print("⚠️ No 'following' list found")
                        return
                    }

                    for friendID in friends {
                        let friendChatRef = db.collection("users").document(friendID).collection("chats").document(user.uid)
                        friendChatRef.setData([
                            "displayName": displayName,
                            "photoURL": photoURL
                        ], merge: true)
                    }

                    print("🔄 Synced updated profile info to \(friends.count) friends")
                }

                dismiss()
            }
        }
    }
}
