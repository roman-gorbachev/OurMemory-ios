import Combine
import Foundation

protocol GameProgressLocalDataSource {
    func progressPublisher() -> AnyPublisher<GameProgress, Never>
    func read() -> GameProgress
    func mergeAndSave(_ incoming: GameProgress) -> GameProgress
    func clear()
}
