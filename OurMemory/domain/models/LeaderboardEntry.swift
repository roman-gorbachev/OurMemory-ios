import Foundation

nonisolated struct LeaderboardEntry: Hashable, Identifiable, Sendable {
    let uid: String
    let displayName: String
    let score: Int
    let level: Int
    let updatedAt: Int64

    var id: String {
        return uid
    }
}
