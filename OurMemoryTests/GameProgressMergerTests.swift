import XCTest
@testable import OurMemory

final class GameProgressMergerTests: XCTestCase {
    func testMatchesSharedProgressVectors() throws {
        let url = try XCTUnwrap(locateVectorsUrl())
        let data = try Data(contentsOf: url)
        let suite = try JSONDecoder().decode(VectorSuite.self, from: data)
        XCTAssertFalse(suite.cases.isEmpty)
        for testCase in suite.cases {
            let merged = GameProgressMerger.merge(
                testCase.first.toDomainModel(),
                testCase.second.toDomainModel()
            )
            let level = GameRankCalculator.level(for: merged.totalScore)
            XCTAssertEqual(merged.totalScore, testCase.expectedTotalScore, testCase.name)
            XCTAssertEqual(level, testCase.expectedLevel, testCase.name)
        }
    }

    private func locateVectorsUrl() -> URL? {
        let bundle = Bundle(for: GameProgressMergerTests.self)
        if let nested = bundle.url(forResource: "progress_test_vectors", withExtension: "json", subdirectory: "game") {
            return nested
        }
        return bundle.url(forResource: "progress_test_vectors", withExtension: "json")
    }

    private struct VectorSuite: Decodable {
        let version: Int
        let cases: [VectorCase]
    }

    private struct VectorCase: Decodable {
        let name: String
        let first: PartialProgressDto
        let second: PartialProgressDto
        let expectedTotalScore: Int
        let expectedLevel: Int
    }

    private struct PartialProgressDto: Decodable {
        let awardScores: [String: Int]?
        let timelineScores: [String: Int]?
        let radioScores: [String: Int]?
        let heroScores: [String: Int]?
        let routeStopScores: [String: Int]?
        let letterScores: [String: Int]?
        let completedDailies: [String]?

        func toDomainModel() -> GameProgress {
            return GameProgress(
                awardScores: awardScores ?? [:],
                timelineScores: timelineScores ?? [:],
                radioScores: radioScores ?? [:],
                heroScores: heroScores ?? [:],
                routeStopScores: routeStopScores ?? [:],
                letterScores: letterScores ?? [:],
                completedDailies: completedDailies ?? [],
                totalScore: 0
            )
        }
    }
}
