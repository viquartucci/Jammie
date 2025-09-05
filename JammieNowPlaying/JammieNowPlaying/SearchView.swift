import SwiftUI

struct SearchView: View {
    var body: some View {
        VStack {
            Text("🔍 Search")
                .font(.title)
                .bold()
                .padding(.top, 40)

            Spacer()

            Text("Search songs, albums, artists, or friends")
                .foregroundColor(.secondary)

            Spacer()
        }
        .padding()
    }
}
