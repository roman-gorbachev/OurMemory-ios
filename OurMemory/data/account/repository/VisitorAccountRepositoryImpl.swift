import Combine
import Foundation

final class VisitorAccountRepositoryImpl: VisitorAccountRepository {
    private let accountDataSource: GoogleAccountDataSource
    private let favoritesLocalDataSource: FavoritesLocalDataSource
    private let favoritesRemoteDataSource: FavoritesRemoteDataSource
    private let accountIndexDataSource: AccountIndexDataSource?
    private let cleanupDataSource: AccountDataCleanupDataSource?
    private let gameProgressLocalDataSource: GameProgressLocalDataSource?

    init(
        accountDataSource: GoogleAccountDataSource,
        favoritesLocalDataSource: FavoritesLocalDataSource,
        favoritesRemoteDataSource: FavoritesRemoteDataSource,
        accountIndexDataSource: AccountIndexDataSource? = nil,
        cleanupDataSource: AccountDataCleanupDataSource? = nil,
        gameProgressLocalDataSource: GameProgressLocalDataSource? = nil
    ) {
        self.accountDataSource = accountDataSource
        self.favoritesLocalDataSource = favoritesLocalDataSource
        self.favoritesRemoteDataSource = favoritesRemoteDataSource
        self.accountIndexDataSource = accountIndexDataSource
        self.cleanupDataSource = cleanupDataSource
        self.gameProgressLocalDataSource = gameProgressLocalDataSource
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

    func deleteAccount(idToken: String, accessToken: String) async -> AccountDeletionResult {
        guard let verifiedAccount = await accountDataSource.reauthenticateWithGoogle(
            idToken: idToken,
            accessToken: accessToken
        ) else {
            return .failed
        }
        do {
            accountIndexDataSource?.resetRegistration()
            try await cleanupDataSource?.deleteUserData(uid: verifiedAccount.uid, email: verifiedAccount.email)
            try await accountDataSource.deleteCurrentUser()
            favoritesLocalDataSource.clearForAccount(uid: verifiedAccount.uid)
            gameProgressLocalDataSource?.clear()
            return .success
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
