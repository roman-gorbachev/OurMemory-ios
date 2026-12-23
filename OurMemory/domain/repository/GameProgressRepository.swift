import Combine
import Foundation

protocol GameProgressRepository {
    func progressPublisher() -> AnyPublisher<GameProgress, Never>
    func currentProgress() -> GameProgress
    func mergeAndSave(_ incoming: GameProgress) -> GameProgress
    func clearLocal()
}
