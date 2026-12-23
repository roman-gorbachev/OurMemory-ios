import Combine
import Foundation

protocol FavoritesLocalDataSource: AnyObject {
    func favoritesPublisher() -> AnyPublisher<Set<String>, Never>
    func archived() -> Set<String>
    func cached(uid: String) -> Set<String>
    func cache(_ values: Set<String>, uid: String)
    func favorites() -> Set<String>
    func remap(_ aliases: [String: String])
    func set(veteranId: String, isFavorite: Bool)
    func clearForAccount(uid: String)
}

extension FavoritesLocalDataSource {
    func remap(_ aliases: [String: String]) {}
    func clearForAccount(uid: String) {}
}
