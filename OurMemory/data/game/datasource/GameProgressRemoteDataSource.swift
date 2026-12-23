import Combine
import Foundation

protocol GameProgressRemoteDataSource: AnyObject {
    func progressPublisher(uid: String) -> AnyPublisher<GameProgress?, Error>
    func read(uid: String) async throws -> GameProgress?
    func write(uid: String, progress: GameProgress) async throws
}
