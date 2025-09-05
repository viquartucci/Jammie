import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct Message: Identifiable {
    var id: String
    var senderID: String
    var text: String
    var timestamp: Date
}

struct PrivateChatView: View {
    var friendID: String
    var friendName: String

    @State private var messages: [Message] = []
    @State private var newMessage = ""
    @State private var listener: ListenerRegistration?

    var body: some View {
        VStack {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(messages) { msg in
                            HStack {
                                if msg.senderID == Auth.auth().currentUser?.uid {
                                    Spacer()
                                    Text(msg.text)
                                        .padding(10)
                                        .background(Color.blue.opacity(0.2))
                                        .cornerRadius(10)
                                } else {
                                    Text(msg.text)
                                        .padding(10)
                                        .background(Color.gray.opacity(0.2))
                                        .cornerRadius(10)
                                    Spacer()
                                }
                            }
                        }
                    }
                    .padding()
                }
                .onChange(of: messages.count) { _ in
                    if let last = messages.last {
                        withAnimation {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }

            Divider()

            HStack {
                TextField("Message...", text: $newMessage)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                Button("Send") {
                    sendMessage()
                }
                .disabled(newMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .navigationTitle(friendName)
        .onAppear {
            listenForMessages()
        }
        .onDisappear {
            listener?.remove()
        }
    }

    private func sendMessage() {
        guard let userID = Auth.auth().currentUser?.uid else { return }

        let trimmed = newMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let chatID = generateChatID(userID1: userID, userID2: friendID)
        let db = Firestore.firestore()
        let messageRef = db.collection("messages").document(chatID).collection("messages").document()

        let messageData: [String: Any] = [
            "senderID": userID,
            "text": trimmed,
            "timestamp": FieldValue.serverTimestamp()
        ]

        messageRef.setData(messageData) { error in
            if let error = error {
                print("❌ Failed to send message: \(error.localizedDescription)")
            } else {
                newMessage = ""
                print("✅ Message sent")
            }
        }

        // Update chat summary for both users
        let summary: [String: Any] = [
            "displayName": friendName,
            "lastMessage": trimmed,
            "lastUpdated": FieldValue.serverTimestamp()
        ]

        db.collection("users").document(userID).collection("chats").document(friendID).setData(summary, merge: true)
        db.collection("users").document(friendID).collection("chats").document(userID).setData([
            "displayName": Auth.auth().currentUser?.displayName ?? "You",
            "lastMessage": trimmed,
            "lastUpdated": FieldValue.serverTimestamp()
        ], merge: true)
    }

    private func listenForMessages() {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        let chatID = generateChatID(userID1: userID, userID2: friendID)

        listener = Firestore.firestore()
            .collection("messages")
            .document(chatID)
            .collection("messages")
            .order(by: "timestamp")
            .addSnapshotListener { snapshot, error in
                guard let docs = snapshot?.documents else { return }

                messages = docs.compactMap { doc in
                    let data = doc.data()
                    guard
                        let senderID = data["senderID"] as? String,
                        let text = data["text"] as? String,
                        let timestamp = (data["timestamp"] as? Timestamp)?.dateValue()
                    else { return nil }

                    return Message(id: doc.documentID, senderID: senderID, text: text, timestamp: timestamp)
                }
            }
    }

    private func generateChatID(userID1: String, userID2: String) -> String {
        return [userID1, userID2].sorted().joined(separator: "_")
    }
}
