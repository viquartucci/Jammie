import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct ChatSummary: Identifiable {
    var id: String // friend user ID
    var displayName: String
    var lastMessage: String
    var timestamp: Date?
    var photoURL: String?
}

struct ChatView: View {
    @State private var chats: [ChatSummary] = []
    @State private var isLoading = true

    var body: some View {
        NavigationView {
            VStack {
                // Test launcher (optional)
                NavigationLink(destination: PrivateChatView(friendID: "anotherTestFriend", friendName: "Another Friend")) {
                    Text("💬 Start Chat with Another Friend")
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(10)
                        .padding(.horizontal)
                }

                List(chats) { chat in
                    NavigationLink(destination: PrivateChatView(friendID: chat.id, friendName: chat.displayName)) {
                        HStack(alignment: .top, spacing: 12) {
                            // 🖼 Profile Picture
                            if let url = chat.photoURL, let imageURL = URL(string: url) {
                                AsyncImage(url: imageURL) { phase in
                                    switch phase {
                                    case .empty:
                                        ProgressView()
                                            .frame(width: 44, height: 44)
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 44, height: 44)
                                            .clipShape(Circle())
                                    case .failure(_):
                                        Image(systemName: "person.crop.circle.fill")
                                            .resizable()
                                            .frame(width: 44, height: 44)
                                            .foregroundColor(.gray)
                                    @unknown default:
                                        EmptyView()
                                    }
                                }
                            } else {
                                Text("👤")
                                    .font(.system(size: 36))
                                    .frame(width: 44, height: 44)
                            }

                            // Chat text
                            VStack(alignment: .leading, spacing: 4) {
                                Text(chat.displayName)
                                    .font(.headline)
                                Text(chat.lastMessage)
                                    .font(.subheadline)
                                    .lineLimit(1)
                                    .foregroundColor(.gray)

                                if let date = chat.timestamp {
                                    Text(timeAgo(from: date))
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(PlainListStyle())
                .navigationTitle("Chats")
                .onAppear {
                    fetchChats()
                }
            }
        }
    }

    private func fetchChats() {
        guard let userID = Auth.auth().currentUser?.uid else { return }

        Firestore.firestore()
            .collection("users")
            .document(userID)
            .collection("chats")
            .order(by: "lastUpdated", descending: true)
            .getDocuments { snapshot, error in
                if let error = error {
                    print("❌ Failed to load chats: \(error.localizedDescription)")
                    return
                }

                self.chats = snapshot?.documents.compactMap { doc in
                    let data = doc.data()
                    return ChatSummary(
                        id: doc.documentID,
                        displayName: data["displayName"] as? String ?? "Unknown",
                        lastMessage: data["lastMessage"] as? String ?? "",
                        timestamp: (data["lastUpdated"] as? Timestamp)?.dateValue(),
                        photoURL: data["photoURL"] as? String
                    )
                } ?? []

                self.isLoading = false
                print("✅ Loaded \(self.chats.count) chats")
            }
    }

    private func timeAgo(from date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
