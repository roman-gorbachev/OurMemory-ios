import Combine
import Foundation

final class FavoritesLocalDataSourceImpl: FavoritesLocalDataSource {
    private static let favoritesKey = "favorite_veterans_guest"

    func archived() -> Set<String> {
        return preferences.read { return Set($0.stringArray(forKey: "favorite_veterans") ?? []) }
    }

    func cached(uid: String) -> Set<String> {
        return preferences.read { return Set($0.stringArray(forKey: "favorite_veterans_uid_" + uid) ?? []) }
    }

    func cache(_ values: Set<String>, uid: String) {
        preferences.edit { $0.set(values.sorted(), forKey: "favorite_veterans_uid_" + uid) }
    }

    private let preferences: PreferencesStore

    init(preferences: PreferencesStore) {
        self.preferences = preferences
    }

    func favoritesPublisher() -> AnyPublisher<Set<String>, Never> {
        return preferences.publisher { return Set($0.stringArray(forKey: Self.favoritesKey) ?? []) }
    }

    func favorites() -> Set<String> {
        return preferences.read { return Set($0.stringArray(forKey: Self.favoritesKey) ?? []) }
    }

    func remap(_ aliases: [String: String]) {
        guard favorites().contains(where: { return aliases[$0] != nil }) else { return }
        preferences.edit { defaults in
            let values = defaults.stringArray(forKey: Self.favoritesKey) ?? []
            let canonical = Set(values.map { return aliases[$0] ?? $0 })
            defaults.set(canonical.sorted(), forKey: Self.favoritesKey)
        }
    }

    func set(veteranId: String, isFavorite: Bool) {
        preferences.edit { defaults in
            var favorites = Set(defaults.stringArray(forKey: Self.favoritesKey) ?? [])
            if isFavorite {
                favorites.insert(veteranId)
            } else {
                favorites.remove(veteranId)
            }
            defaults.set(favorites.sorted(), forKey: Self.favoritesKey)
        }
    }

    func clearForAccount(uid: String) {
        preferences.edit { defaults in
            defaults.removeObject(forKey: "favorite_veterans_uid_" + uid)
            defaults.removeObject(forKey: Self.favoritesKey)
        }
    }
}
