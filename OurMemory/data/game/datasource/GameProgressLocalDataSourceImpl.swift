import Combine
import Foundation

final class GameProgressLocalDataSourceImpl: GameProgressLocalDataSource {
    private static let storageKey = "game_progress_v1"

    private let preferences: PreferencesStore
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(preferences: PreferencesStore) {
        self.preferences = preferences
    }

    func progressPublisher() -> AnyPublisher<GameProgress, Never> {
        return preferences.publisher { [decoder] defaults in
            return Self.decode(defaults.data(forKey: Self.storageKey), decoder: decoder)
        }
    }

    func read() -> GameProgress {
        return preferences.read { [decoder] defaults in
            return Self.decode(defaults.data(forKey: Self.storageKey), decoder: decoder)
        }
    }

    func mergeAndSave(_ incoming: GameProgress) -> GameProgress {
        var merged = GameProgress()
        preferences.edit { [encoder, decoder] defaults in
            let stored = Self.decode(defaults.data(forKey: Self.storageKey), decoder: decoder)
            merged = GameProgressMerger.merge(stored, incoming)
            if let encoded = try? encoder.encode(merged) {
                defaults.set(encoded, forKey: Self.storageKey)
            }
        }
        return merged
    }

    func clear() {
        preferences.edit { defaults in
            defaults.removeObject(forKey: Self.storageKey)
        }
    }

    private static func decode(_ data: Data?, decoder: JSONDecoder) -> GameProgress {
        guard let data, let decoded = try? decoder.decode(GameProgress.self, from: data) else {
            return GameProgress()
        }
        return GameProgressMerger.merge(GameProgress(), decoded)
    }
}
