import Foundation

nonisolated enum GameRankCalculator {
    private static let minScore = 0
    private static let pathfinderMinScore = 200
    private static let expertMinScore = 500
    private static let keeperMinScore = 1000
    private static let chroniclerMinScore = 1500
    private static let levelNovice = 1
    private static let levelPathfinder = 2
    private static let levelExpert = 3
    private static let levelKeeper = 4
    private static let levelChronicler = 5

    static func level(for score: Int) -> Int {
        let safeScore = max(minScore, score)
        if safeScore >= chroniclerMinScore {
            return levelChronicler
        }
        if safeScore >= keeperMinScore {
            return levelKeeper
        }
        if safeScore >= expertMinScore {
            return levelExpert
        }
        if safeScore >= pathfinderMinScore {
            return levelPathfinder
        }
        return levelNovice
    }
}
