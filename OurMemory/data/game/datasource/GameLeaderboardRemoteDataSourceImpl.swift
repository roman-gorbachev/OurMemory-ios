import Combine
import FirebaseDatabase
import Foundation

final class GameLeaderboardRemoteDataSourceImpl: GameLeaderboardRemoteDataSource {
    private static let fieldDisplayName = "displayName"
    private static let fieldScore = "score"
    private static let fieldLevel = "level"
    private static let fieldUpdatedAt = "updatedAt"
    private static let maxScore = 10_000
    private static let minLevel = 1
    private static let maxLevel = 5

    private let root: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
    }

    func topEntriesPublisher(limit: UInt) -> AnyPublisher<[LeaderboardEntry], Error> {
        let query = root.child(DatabaseNodes.gameLeaderboard)
            .queryOrdered(byChild: Self.fieldScore)
            .queryLimited(toLast: limit)
        let subject = PassthroughSubject<[LeaderboardEntry], Error>()
        let handle = query.observe(.value, with: { snapshot in
            var entries: [LeaderboardEntry] = []
            for case let child as DataSnapshot in snapshot.children {
                if let entry = Self.parseEntry(child) {
                    entries.append(entry)
                }
            }
            entries.sort { lhs, rhs in
                if lhs.score != rhs.score {
                    return lhs.score > rhs.score
                }
                return lhs.updatedAt < rhs.updatedAt
            }
            subject.send(entries)
        }, withCancel: { error in
            subject.send(completion: .failure(error))
        })
        return subject
            .handleEvents(receiveCancel: { query.removeObserver(withHandle: handle) })
            .eraseToAnyPublisher()
    }

    func isBanned(uid: String) async throws -> Bool {
        let snapshot = try await root.child(DatabaseNodes.leaderboardBans).child(uid).getData()
        return snapshot.exists()
    }

    func writeEntry(uid: String, displayName: String, score: Int, level: Int) async throws {
        let payload: [String: Any] = [
            Self.fieldDisplayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines),
            Self.fieldScore: min(Self.maxScore, max(0, score)),
            Self.fieldLevel: min(Self.maxLevel, max(Self.minLevel, level)),
            Self.fieldUpdatedAt: ServerValue.timestamp()
        ]
        try await root.child(DatabaseNodes.gameLeaderboard).child(uid).setValue(payload)
    }

    private static func parseEntry(_ snapshot: DataSnapshot) -> LeaderboardEntry? {
        guard !snapshot.key.isEmpty,
              let dict = snapshot.value as? [String: Any],
              let rawName = dict[fieldDisplayName] as? String else {
            return nil
        }
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let scoreNumber = dict[fieldScore] as? NSNumber else {
            return nil
        }
        let level = (dict[fieldLevel] as? NSNumber)?.intValue ?? minLevel
        let updatedAt = (dict[fieldUpdatedAt] as? NSNumber)?.int64Value ?? 0
        return LeaderboardEntry(
            uid: snapshot.key,
            displayName: name,
            score: scoreNumber.intValue,
            level: level,
            updatedAt: updatedAt
        )
    }
}
