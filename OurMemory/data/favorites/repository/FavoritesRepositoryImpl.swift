import Combine
import Foundation

final class FavoritesRepositoryImpl: FavoritesRepository {
    private let editorial: VeteranAliasSource?
    private let localDataSource: FavoritesLocalDataSource
    private let remoteDataSource: FavoritesRemoteDataSource
    private let accountDataSource: GoogleAccountDataSource
    private let favoritesSubject = CurrentValueSubject<Set<String>, Never>([])
    private let failed = CurrentValueSubject<Bool, Never>(false)
    private var writing = Set<String>()
    private var cancellable: AnyCancellable?

    init(
        localDataSource: FavoritesLocalDataSource,
        remoteDataSource: FavoritesRemoteDataSource,
        accountDataSource: GoogleAccountDataSource,
        editorial: VeteranAliasSource? = nil
    ) {
        self.editorial = editorial
        self.localDataSource = localDataSource
        self.remoteDataSource = remoteDataSource
        self.accountDataSource = accountDataSource
        reconnect()
    }

    func syncErrors() -> AnyPublisher<Bool, Never> {
        return failed.removeDuplicates().eraseToAnyPublisher()
    }

    func reconnect() {
        cancellable = nil
        failed.send(false)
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
        try await remoteDataSource.set(uid: uid, veteranId: veteranId, isFavorite: isFavorite)
        if failed.value, accountDataSource.currentAccount()?.uid == uid { reconnect() }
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
        let errors = failed
        return accountDataSource.accountPublisher()
            .map { return $0?.uid }
            .removeDuplicates()
            .map { uid -> AnyPublisher<Set<String>, Never> in
                errors.send(false)
                guard let uid else {
                    return local
                }
                return remote.favoritesPublisher(uid: uid)
                    .handleEvents(receiveOutput: { cache.cache($0, uid: uid) })
                    .retry(1)
                    .catch { _ in
                        errors.send(true)
                        return Just(cache.cached(uid: uid))
                    }
                    .prepend(cache.cached(uid: uid))
                    .eraseToAnyPublisher()
            }
            .switchToLatest()
            .eraseToAnyPublisher()
    }
}
