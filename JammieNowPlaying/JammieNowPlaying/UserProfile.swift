import Foundation

struct UserProfile: Codable, Identifiable {
    let id: String // same as Firebase Auth UID
    let displayName: String
}
