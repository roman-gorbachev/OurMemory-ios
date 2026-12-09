import Combine
import Foundation

protocol FavoritesLocalDataSource: AnyObject {
    func favoritesPublisher() -> AnyPublisher<Set<String>, Never>
    func favorites() -> Set<String>
    func remap(_ aliases: [String: String])
    func set(veteranId: String, isFavorite: Bool)
}

extension FavoritesLocalDataSource {
    func remap(_ aliases: [String: String]) {}
}
