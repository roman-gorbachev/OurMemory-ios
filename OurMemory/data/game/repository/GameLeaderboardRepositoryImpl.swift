import Combine
import Foundation

final class GameLeaderboardRepositoryImpl: GameLeaderboardRepository {
    private static let topLimit: UInt = 50
    private static let reportPrefix = "[Рейтинг] Жалоба на имя:"

    private let remoteDataSource: GameLeaderboardRemoteDataSource
    private let feedbackRepository: FeedbackRepository

    init(
        remoteDataSource: GameLeaderboardRemoteDataSource,
        feedbackRepository: FeedbackRepository
    ) {
        self.remoteDataSource = remoteDataSource
        self.feedbackRepository = feedbackRepository
    }

    func topEntriesPublisher() -> AnyPublisher<[LeaderboardEntry], Error> {
        return remoteDataSource.topEntriesPublisher(limit: Self.topLimit)
    }

    func isUserBanned(uid: String) async throws -> Bool {
        return try await remoteDataSource.isBanned(uid: uid)
    }

    func publishScore(uid: String, displayName: String, score: Int, level: Int) async throws {
        try await remoteDataSource.writeEntry(uid: uid, displayName: displayName, score: score, level: level)
    }

    func reportNickname(targetUid: String, displayName: String, reporterContact: String) async throws {
        let draft = FeedbackDraft(
            type: .other,
            text: "\(Self.reportPrefix) uid=\(targetUid) name=\(displayName)",
            contact: reporterContact,
            veteranId: ""
        )
        try await feedbackRepository.send(draft)
    }
}
