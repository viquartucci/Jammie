import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct SettingsView: View {
    @Binding var isAuthenticated: Bool
    @AppStorage("displayName") var displayName: String = ""
    @AppStorage("enableBackgroundRefresh") var enableBackgroundRefresh: Bool = true
    @Environment(\.dismiss) var dismiss
    @State private var shareNowPlaying: Bool = true
    @State private var showingEditProfile = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Your Info")) {
                    TextField("Display Name", text: $displayName)
                        .autocapitalization(.words)

                    Button("Edit Profile") {
                        showingEditProfile = true
                    }
                    .sheet(isPresented: $showingEditProfile) {
                        EditProfileView()
                    }
                }

                Section(header: Text("Privacy")) {
                    Toggle("Share now playing", isOn: $shareNowPlaying)
                        .onChange(of: shareNowPlaying) { _, newValue in
                            saveShareNowPlayingPreference()
                            UserDefaults.standard.set(newValue, forKey: "shareNowPlaying")
                        }

                    Toggle("Enable background refresh", isOn: $enableBackgroundRefresh)
                        .onChange(of: enableBackgroundRefresh) {
                            print("🔄 Background refresh changed")
                        }
                }

                Section {
                    Button(role: .destructive) {
                        handleLogout()
                    } label: {
                        Text("Log Out")
                    }
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                print("🔐 Current user UID: \(Auth.auth().currentUser?.uid ?? "nil")")
                loadShareNowPlayingPreference()
            }
        }
    }

    private func handleLogout() {
        do {
            try Auth.auth().signOut()
            isAuthenticated = false
            print("🚪 User signed out")
        } catch {
            print("❌ Error signing out: \(error.localizedDescription)")
        }
    }

    func saveShareNowPlayingPreference(to newValue: Bool) {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()
        db.collection("users").document(userID).setData(["shareNowPlaying": newValue], merge: true) { error in
            if let error = error {
                print("❌ Failed to update shareNowPlaying: \(error)")
            } else {
                print("✅ shareNowPlaying updated to \(newValue)")
            }
        }
    }

    func loadShareNowPlayingPreference() {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        db.collection("users").document(userID).getDocument { snapshot, error in
            if let data = snapshot?.data(),
               let preference = data["shareNowPlaying"] as? Bool {
                shareNowPlaying = preference
                UserDefaults.standard.set(preference, forKey: "shareNowPlaying")
                print("✅ Loaded shareNowPlaying: \(preference)")
            }
        }
    }

    func saveShareNowPlayingPreference() {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        let db = Firestore.firestore()

        db.collection("users").document(userID).updateData([
            "shareNowPlaying": shareNowPlaying
        ]) { error in
            if let error = error {
                print("⚠️ Error saving shareNowPlaying: \(error.localizedDescription)")
            } else {
                print("✅ shareNowPlaying saved: \(shareNowPlaying)")
            }
        }
    }
}
