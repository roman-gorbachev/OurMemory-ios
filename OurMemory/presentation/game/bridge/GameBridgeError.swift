import Foundation

nonisolated struct GameBridgeError: Equatable, Codable, Sendable {
    let code: String
    let message: String
    let retryable: Bool
}
