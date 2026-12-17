import Combine
import Foundation

protocol FavoritesRepository: AnyObject {
    func favoritesPublisher() -> AnyPublisher<Set<String>, Never>
    func syncErrors() -> AnyPublisher<Bool, Never>
    func reconnect()
    func toggle(veteranId: String) async throws
}
