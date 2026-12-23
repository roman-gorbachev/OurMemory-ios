import Foundation

nonisolated struct GameHostConfig: Equatable, Sendable {
    let isDarkTheme: Bool
    let fontScale: Double
    let locale: String
    let safeArea: GameSafeArea
    let reducedMotion: Bool
}
