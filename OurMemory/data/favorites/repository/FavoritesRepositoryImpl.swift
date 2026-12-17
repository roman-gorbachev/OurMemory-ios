import Combine
import Foundation

final class FavoritesRepositoryImpl: FavoritesRepository {
    private let editorial: VeteranEditorialDataSource?
    private let localDataSource: FavoritesLocalDataSource
    private let remoteDataSource: FavoritesRemoteDataSource
    private let accountDataSource: GoogleAccountDataSource
    private let favoritesSubject = CurrentValueSubject<Set<String>, Never>([])
    private var writing = Set<String>()
    private var cancellable: AnyCancellable?

    init(
        localDataSource: FavoritesLocalDataSource,
        remoteDataSource: FavoritesRemoteDataSource,
        accountDataSource: GoogleAccountDataSource,
        editorial: VeteranEditorialDataSource? = nil
    ) {
        self.editorial = editorial
        self.localDataSource = localDataSource
        self.remoteDataSource = remoteDataSource
        self.accountDataSource = accountDataSource
        cancellable = observeFavorites().sink { [weak self] favorites in
            self?.favoritesSubject.send(favorites)
            if favorites.contains(where: { return Int($0) == nil }) {
                Task { await self?.migrateLocal() }
            }
        }
    }

    func favoritesPublisher() -> AnyPublisher<Set<String>, Never> {
        return favoritesSubject.removeDuplicates().eraseToAnyPublisher()
    }

    func toggle(veteranId: String) async throws {
        let uid = accountDataSource.currentAccount()?.uid
        guard writing.insert(veteranId).inserted else { return }
        defer { writing.remove(veteranId) }
        if uid == nil { await migrateLocal() }
        guard uid == accountDataSource.currentAccount()?.uid else { throw CancellationError() }
        let isFavorite = !favoritesSubject.value.contains(veteranId)
        guard let uid else {
            localDataSource.set(veteranId: veteranId, isFavorite: isFavorite)
            return
        }
        do {
            try await remoteDataSource.set(uid: uid, veteranId: veteranId, isFavorite: isFavorite)
        }
    }

    private func migrateLocal() async {
        guard localDataSource.favorites().contains(where: { return Int($0) == nil }),
              let aliases = try? await editorial?.aliases() else { return }
        localDataSource.remap(aliases)
    }

    private func observeFavorites() -> AnyPublisher<Set<String>, Never> {
        let local = localDataSource.favoritesPublisher()
        let remote = remoteDataSource
        let cache = localDataSource
        return accountDataSource.accountPublisher()
            .map { return $0?.uid }
            .removeDuplicates()
            .map { uid -> AnyPublisher<Set<String>, Never> in
                guard let uid else {
                    return local
                }
                return remote.favoritesPublisher(uid: uid)
                    .handleEvents(receiveOutput: { cache.cache($0, uid: uid) })
                    .retry(1)
                    .catch { _ in return Just(cache.cached(uid: uid)) }
                    .prepend(cache.cached(uid: uid))
                    .eraseToAnyPublisher()
            }
            .switchToLatest()
            .eraseToAnyPublisher()
    }
}
