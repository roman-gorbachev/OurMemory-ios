import Combine
import Foundation

final class TourProgressRepositoryImpl: TourProgressRepository {
    private static let keyPrefix = "tour_v2/"

    private let preferences: PreferencesStore

    init(preferences: PreferencesStore) {
        self.preferences = preferences
    }

    func progressPublisher() -> AnyPublisher<[String: Set<TourStopKey>], Never> {
        return preferences.publisher { defaults in
            var progress: [String: Set<TourStopKey>] = [:]
            for (key, value) in defaults.dictionaryRepresentation() where key.hasPrefix(Self.keyPrefix) {
                guard let data = value as? Data else { continue }
                progress[String(key.dropFirst(Self.keyPrefix.count))] = try? JSONDecoder().decode(Set<TourStopKey>.self, from: data)
            }
            return progress
        }
    }

    func legacy(_ id: String) -> Set<Int>? {
        return preferences.read { defaults in
            guard defaults.data(forKey: Self.keyPrefix + id) == nil,
                  let old = defaults.stringArray(forKey: "tour_progress_" + id) else { return nil }
            return Set(old.compactMap { return Int($0) })
        }
    }

    func migrate(_ id: String, keys: Set<TourStopKey>) {
        guard let data = try? JSONEncoder().encode(keys) else { return }
        preferences.edit { $0.set(data, forKey: Self.keyPrefix + id) }
    }

    func toggleStop(tourId: String, key: TourStopKey) {
        let data = preferences.read { return $0.data(forKey: Self.keyPrefix + tourId) }
        var keys = data.flatMap { return try? JSONDecoder().decode(Set<TourStopKey>.self, from: $0) } ?? []
        keys.formSymmetricDifference([key])
        migrate(tourId, keys: keys)
    }

    func reset(tourId: String) {
        migrate(tourId, keys: [])
    }
}
