import Foundation

extension Date {
    func timeAgoDisplay() -> String {
        let secondsAgo = Int(Date().timeIntervalSince(self))

        let minute = 60
        let hour = 60 * minute
        let day = 24 * hour

        let quotient: Int
        let unit: String

        if secondsAgo < minute {
            return "Just now"
        } else if secondsAgo < hour {
            quotient = secondsAgo / minute
            unit = "min"
        } else if secondsAgo < day {
            quotient = secondsAgo / hour
            unit = "h"
        } else {
            quotient = secondsAgo / day
            unit = "d"
        }

        return "\(quotient) \(unit) ago"
    }
}
