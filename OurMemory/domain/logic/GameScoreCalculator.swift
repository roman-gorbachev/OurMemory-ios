import Foundation

nonisolated enum GameScoreCalculator {
    static let minPoints = 0
    static let maxAwardPoints = 10
    static let maxTimelinePoints = 20
    static let maxRadioPoints = 15
    static let maxHeroPoints = 10
    static let maxCountedHeroes = 40
    static let maxRouteStopPoints = 40
    static let maxLetterPoints = 30
    static let dailyChallengePoints = 50

    static func totalScore(_ progress: GameProgress) -> Int {
        let awards = sumClamped(progress.awardScores, maxPoints: maxAwardPoints)
        let timeline = sumClamped(progress.timelineScores, maxPoints: maxTimelinePoints)
        let radio = sumClamped(progress.radioScores, maxPoints: maxRadioPoints)
        let heroes = progress.heroScores.values
            .map { return clamp($0, min: minPoints, max: maxHeroPoints) }
            .sorted(by: >)
            .prefix(maxCountedHeroes)
            .reduce(0, +)
        let routes = sumClamped(progress.routeStopScores, maxPoints: maxRouteStopPoints)
        let letters = sumClamped(progress.letterScores, maxPoints: maxLetterPoints)
        let dailies = Set(progress.completedDailies).count * dailyChallengePoints
        return awards + timeline + radio + heroes + routes + letters + dailies
    }

    private static func sumClamped(_ scores: [String: Int], maxPoints: Int) -> Int {
        return scores.values.reduce(0) { partial, value in
            return partial + clamp(value, min: minPoints, max: maxPoints)
        }
    }

    private static func clamp(_ value: Int, min lower: Int, max upper: Int) -> Int {
        return Swift.min(upper, Swift.max(lower, value))
    }
}
