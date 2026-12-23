import Foundation

nonisolated enum GameProgressMerger {
    static func merge(_ first: GameProgress, _ second: GameProgress) -> GameProgress {
        let awardScores = mergeMax(first.awardScores, second.awardScores, maxPoints: GameScoreCalculator.maxAwardPoints)
        let timelineScores = mergeMax(
            first.timelineScores,
            second.timelineScores,
            maxPoints: GameScoreCalculator.maxTimelinePoints
        )
        let radioScores = mergeMax(first.radioScores, second.radioScores, maxPoints: GameScoreCalculator.maxRadioPoints)
        let heroScores = mergeMax(first.heroScores, second.heroScores, maxPoints: GameScoreCalculator.maxHeroPoints)
        let routeStopScores = mergeMax(
            first.routeStopScores,
            second.routeStopScores,
            maxPoints: GameScoreCalculator.maxRouteStopPoints
        )
        let letterScores = mergeMax(
            first.letterScores,
            second.letterScores,
            maxPoints: GameScoreCalculator.maxLetterPoints
        )
        let dailies = Array(Set(first.completedDailies).union(second.completedDailies)).sorted()
        var merged = GameProgress(
            awardScores: awardScores,
            timelineScores: timelineScores,
            radioScores: radioScores,
            heroScores: heroScores,
            routeStopScores: routeStopScores,
            letterScores: letterScores,
            completedDailies: dailies,
            totalScore: GameScoreCalculator.minPoints
        )
        merged.totalScore = GameScoreCalculator.totalScore(merged)
        return merged
    }

    private static func mergeMax(
        _ left: [String: Int],
        _ right: [String: Int],
        maxPoints: Int
    ) -> [String: Int] {
        var result: [String: Int] = [:]
        let keys = Set(left.keys).union(right.keys)
        for key in keys {
            let best = max(left[key] ?? GameScoreCalculator.minPoints, right[key] ?? GameScoreCalculator.minPoints)
            let clamped = min(maxPoints, max(GameScoreCalculator.minPoints, best))
            if clamped > GameScoreCalculator.minPoints {
                result[key] = clamped
            }
        }
        return result
    }
}
