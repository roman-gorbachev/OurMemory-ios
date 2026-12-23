import Foundation

nonisolated struct GameSafeArea: Equatable, Codable, Sendable {
    let top: Int
    let bottom: Int
    let left: Int
    let right: Int
}
