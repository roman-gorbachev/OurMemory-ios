import Combine
import Foundation

protocol GameLeaderboardRepository: AnyObject {
    func topEntriesPublisher() -> AnyPublisher<[LeaderboardEntry], Error>
    func isUserBanned(uid: String) async throws -> Bool
    func publishScore(uid: String, displayName: String, score: Int, level: Int) async throws
    func reportNickname(targetUid: String, displayName: String, reporterContact: String) async throws
}
