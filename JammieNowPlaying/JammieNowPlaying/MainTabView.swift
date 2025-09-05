import SwiftUI
import FirebaseAuth
import Firebase


struct MainTabView: View {
    @Binding var isAuthenticated: Bool
    var body: some View {
        TabView {
            MainFeedView()
                .tabItem {
                    Image(systemName: "music.note.house.fill")
                    Text("Home")
                }

            ChatView()
                .tabItem {
                    Label("Chat", systemImage: "bubble.left.and.bubble.right")
                }

            FriendSearchView()
                .tabItem {
                    Image(systemName: "magnifyingglass")
                    Text("Search")
                }

            SettingsView(isAuthenticated: $isAuthenticated)
                .tabItem {
                    Image(systemName: "gearshape.fill")
                    Text("Settings")
                }
        }
    }
}

#Preview {
    MainTabView(isAuthenticated: .constant(true))
}
