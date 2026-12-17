import Combine
import Foundation

final class VisitorAccountRepositoryImpl: VisitorAccountRepository {
    private let accountDataSource: GoogleAccountDataSource
    private let favoritesLocalDataSource: FavoritesLocalDataSource
    private let favoritesRemoteDataSource: FavoritesRemoteDataSource

    init(
        accountDataSource: GoogleAccountDataSource,
        favoritesLocalDataSource: FavoritesLocalDataSource,
        favoritesRemoteDataSource: FavoritesRemoteDataSource
    ) {
        self.accountDataSource = accountDataSource
        self.favoritesLocalDataSource = favoritesLocalDataSource
        self.favoritesRemoteDataSource = favoritesRemoteDataSource
    }

    func accountPublisher() -> AnyPublisher<VisitorAccount?, Never> {
        return accountDataSource.accountPublisher()
    }

    func signInWithGoogle(idToken: String, accessToken: String) async -> GoogleSignInResult {
        do {
            let account = try await accountDataSource.signInWithGoogle(idToken: idToken, accessToken: accessToken)
            return account == nil ? .failed : .success
        } catch is CancellationError {
            return .confirmationRequired
        } catch {
            return .failed
        }
    }

    func confirmSwitch(_ accept: Bool) async -> Bool {
        return await accountDataSource.confirmSwitch(accept) != nil
    }

    func importOptions() -> Set<String> {
        return favoritesLocalDataSource.archived().union(favoritesLocalDataSource.favorites())
    }

    func importFavorites(_ ids: Set<String>, uid: String) async throws {
        guard uid == accountDataSource.currentAccount()?.uid else { throw CancellationError() }
        try await favoritesRemoteDataSource.addAll(uid: uid, veteranIds: ids.intersection(importOptions()))
    }

    func signOut() throws {
        try accountDataSource.signOut()
    }
}
