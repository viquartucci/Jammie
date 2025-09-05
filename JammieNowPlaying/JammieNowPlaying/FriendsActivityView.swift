import SwiftUI

struct FriendsActivityView: View {
    let friends: [Friend]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Friends' Activity")
                .font(.headline)
                .padding(.horizontal)

            ForEach(friends, id: \.id) { (friend: Friend) in
                HStack(spacing: 12) {
                    if let urlString = friend.albumArtURL,
                       let url = URL(string: urlString) {
                        AsyncImage(url: url) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Color.gray.opacity(0.3)
                        }
                        .frame(width: 50, height: 50)
                        .cornerRadius(6)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(friend.name)
                            .font(.subheadline)
                            .bold()
                        Text(friend.songName)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        if let updated = friend.lastUpdated {
                            Text(updated.timeAgoDisplay())
                                .font(.caption2)
                                .foregroundColor(.gray)
                        }
                    }

                    Spacer()
                }
                .padding(.horizontal)
            }
        }
    }
}
