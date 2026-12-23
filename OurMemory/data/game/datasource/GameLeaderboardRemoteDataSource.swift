import Combine
import Foundation

protocol GameLeaderboardRemoteDataSource: AnyObject {
    func topEntriesPublisher(limit: UInt) -> AnyPublisher<[LeaderboardEntry], Error>
    func isBanned(uid: String) async throws -> Bool
    func writeEntry(uid: String, displayName: String, score: Int, level: Int) async throws
}
