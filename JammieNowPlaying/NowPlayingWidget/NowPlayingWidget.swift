import WidgetKit
import SwiftUI

struct NowPlayingEntry: TimelineEntry {
    let date: Date
    let trackName: String
    let artistName: String
    let albumArtURL: String?
}

struct NowPlayingProvider: TimelineProvider {
    func placeholder(in context: Context) -> NowPlayingEntry {
        NowPlayingEntry(date: Date(), trackName: "Placeholder Song", artistName: "Placeholder Artist", albumArtURL: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (NowPlayingEntry) -> ()) {
        let entry = loadEntry()
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NowPlayingEntry>) -> ()) {
        let entry = loadEntry()
        let timeline = Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(15)))
        completion(timeline)
    }

    private func loadEntry() -> NowPlayingEntry {
        let sharedDefaults = UserDefaults(suiteName: "group.com.viquartucci.JammieNowPlaying")
        let track = sharedDefaults?.string(forKey: "trackName") ?? "No song"
        let artist = sharedDefaults?.string(forKey: "artistName") ?? "Unknown"
        let albumArtURL = sharedDefaults?.string(forKey: "albumArtURL")
        
        return NowPlayingEntry(date: Date(), trackName: track, artistName: artist, albumArtURL: albumArtURL)
    }
}

struct NowPlayingWidgetEntryView: View {
    var entry: NowPlayingProvider.Entry

    var body: some View {
        HStack {
            if let urlString = entry.albumArtURL, let url = URL(string: urlString) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.gray.opacity(0.3)
                }
                .frame(width: 50, height: 50)
                .clipped()
                .cornerRadius(6)
            }

            VStack(alignment: .leading) {
                Text(entry.trackName)
                    .font(.headline)
                    .lineLimit(1)
                Text(entry.artistName)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()
        }
        .padding()
        .containerBackground(for: .widget) {
            Color(.systemBackground)
        }
    }
}

@main
struct NowPlayingWidget: Widget {
    let kind: String = "NowPlayingWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NowPlayingProvider()) { entry in
            NowPlayingWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Now Playing")
        .description("Shows your currently playing Spotify track.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
