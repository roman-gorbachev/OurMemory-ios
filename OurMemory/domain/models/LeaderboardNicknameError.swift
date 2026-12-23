import Foundation

nonisolated enum LeaderboardNicknameError: Equatable, Sendable {
    case tooShortOrLong
    case invalidCharacters
    case offensive
}
