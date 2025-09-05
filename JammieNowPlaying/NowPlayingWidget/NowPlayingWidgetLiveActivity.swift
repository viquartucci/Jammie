//
//  NowPlayingWidgetLiveActivity.swift
//  NowPlayingWidget
//
//  Created by Vinny Peron on 7/11/25.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct NowPlayingWidgetAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct NowPlayingWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NowPlayingWidgetAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("Hello \(context.state.emoji)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "http://www.apple.com"))
            .keylineTint(Color.red)
        }
    }
}

extension NowPlayingWidgetAttributes {
    fileprivate static var preview: NowPlayingWidgetAttributes {
        NowPlayingWidgetAttributes(name: "World")
    }
}

extension NowPlayingWidgetAttributes.ContentState {
    fileprivate static var smiley: NowPlayingWidgetAttributes.ContentState {
        NowPlayingWidgetAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: NowPlayingWidgetAttributes.ContentState {
         NowPlayingWidgetAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: NowPlayingWidgetAttributes.preview) {
   NowPlayingWidgetLiveActivity()
} contentStates: {
    NowPlayingWidgetAttributes.ContentState.smiley
    NowPlayingWidgetAttributes.ContentState.starEyes
}
