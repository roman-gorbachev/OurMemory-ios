import Foundation

nonisolated enum GoogleSignInResult: Hashable, Sendable {
    case success
    case failed
    case confirmationRequired
}
