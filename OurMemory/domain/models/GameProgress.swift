import Foundation

nonisolated struct GameProgress: Equatable, Hashable, Codable, Sendable {
    var awardScores: [String: Int]
    var timelineScores: [String: Int]
    var radioScores: [String: Int]
    var heroScores: [String: Int]
    var routeStopScores: [String: Int]
    var letterScores: [String: Int]
    var completedDailies: [String]
    var totalScore: Int

    init(
        awardScores: [String: Int] = [:],
        timelineScores: [String: Int] = [:],
        radioScores: [String: Int] = [:],
        heroScores: [String: Int] = [:],
        routeStopScores: [String: Int] = [:],
        letterScores: [String: Int] = [:],
        completedDailies: [String] = [],
        totalScore: Int = 0
    ) {
        self.awardScores = awardScores
        self.timelineScores = timelineScores
        self.radioScores = radioScores
        self.heroScores = heroScores
        self.routeStopScores = routeStopScores
        self.letterScores = letterScores
        self.completedDailies = completedDailies
        self.totalScore = totalScore
    }
}
