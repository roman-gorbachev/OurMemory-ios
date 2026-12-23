import Combine
import FirebaseDatabase
import Foundation

final class GameProgressRemoteDataSourceImpl: GameProgressRemoteDataSource {
    private static let fieldAwardScores = "awardScores"
    private static let fieldTimelineScores = "timelineScores"
    private static let fieldRadioScores = "radioScores"
    private static let fieldHeroScores = "heroScores"
    private static let fieldRouteStopScores = "routeStopScores"
    private static let fieldLetterScores = "letterScores"
    private static let fieldCompletedDailies = "completedDailies"
    private static let fieldTotalScore = "totalScore"
    private static let fieldUpdatedAt = "updatedAt"
    private static let maxStoredScore = 10_000

    private let root: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
    }

    func progressPublisher(uid: String) -> AnyPublisher<GameProgress?, Error> {
        let ref = progressRef(uid: uid)
        let subject = PassthroughSubject<GameProgress?, Error>()
        let handle = ref.observe(.value, with: { snapshot in
            subject.send(Self.parseSnapshot(snapshot))
        }, withCancel: { error in
            subject.send(completion: .failure(error))
        })
        return subject
            .handleEvents(receiveCancel: { ref.removeObserver(withHandle: handle) })
            .eraseToAnyPublisher()
    }

    func read(uid: String) async throws -> GameProgress? {
        let snapshot = try await progressRef(uid: uid).getData()
        return Self.parseSnapshot(snapshot)
    }

    func write(uid: String, progress: GameProgress) async throws {
        let clampedScore = min(Self.maxStoredScore, max(0, progress.totalScore))
        let payload: [String: Any] = [
            Self.fieldAwardScores: progress.awardScores,
            Self.fieldTimelineScores: progress.timelineScores,
            Self.fieldRadioScores: progress.radioScores,
            Self.fieldHeroScores: progress.heroScores,
            Self.fieldRouteStopScores: progress.routeStopScores,
            Self.fieldLetterScores: progress.letterScores,
            Self.fieldCompletedDailies: progress.completedDailies.sorted(),
            Self.fieldTotalScore: clampedScore,
            Self.fieldUpdatedAt: ServerValue.timestamp()
        ]
        try await progressRef(uid: uid).setValue(payload)
    }

    private func progressRef(uid: String) -> DatabaseReference {
        return root.child(DatabaseNodes.users).child(uid).child(DatabaseNodes.gameProgress)
    }

    private static func parseSnapshot(_ snapshot: DataSnapshot) -> GameProgress? {
        guard snapshot.exists(), let dict = snapshot.value as? [String: Any] else {
            return nil
        }
        let base = GameProgress(
            awardScores: readScoreMap(dict[fieldAwardScores]),
            timelineScores: readScoreMap(dict[fieldTimelineScores]),
            radioScores: readScoreMap(dict[fieldRadioScores]),
            heroScores: readScoreMap(dict[fieldHeroScores]),
            routeStopScores: readScoreMap(dict[fieldRouteStopScores]),
            letterScores: readScoreMap(dict[fieldLetterScores]),
            completedDailies: readDailies(dict[fieldCompletedDailies]),
            totalScore: 0
        )
        return GameProgressMerger.merge(GameProgress(), base)
    }

    private static func readScoreMap(_ raw: Any?) -> [String: Int] {
        guard let map = raw as? [String: Any] else {
            return [:]
        }
        var result: [String: Int] = [:]
        for (key, value) in map {
            if let number = value as? NSNumber {
                result[key] = number.intValue
            }
        }
        return result
    }

    private static func readDailies(_ raw: Any?) -> [String] {
        if let array = raw as? [String] {
            return array.filter { return !$0.isEmpty }
        }
        if let dict = raw as? [String: Any] {
            return dict.values.compactMap { return $0 as? String }.filter { return !$0.isEmpty }
        }
        return []
    }
}
