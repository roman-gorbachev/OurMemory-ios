import Combine
import XCTest
@testable import OurMemory

@MainActor
final class VisitorAccountDeletionTests: XCTestCase {
    func testFailedReauthenticationLeavesCloudAndLocalDataUntouched() async {
        let log = EventLog()
        let repo = makeRepository(log: log, reauthAccount: nil)

        let result = await repo.deleteAccount(idToken: "expired", accessToken: "expired")

        XCTAssertEqual(result, .failed)
        XCTAssertEqual(log.events, ["reauth"])
    }

    func testDeletesInSafeOrderAfterReauthentication() async {
        let log = EventLog()
        let account = VisitorAccount(uid: "uid_42", name: "Test", email: "user@example.com", photoUrl: "")
        let repo = makeRepository(log: log, reauthAccount: account)

        let result = await repo.deleteAccount(idToken: "fresh", accessToken: "fresh")

        XCTAssertEqual(result, .success)
        XCTAssertEqual(
            log.events,
            [
                "reauth",
                "resetIndex",
                "deleteRtdb:uid_42:user@example.com",
                "deleteAuth",
                "clearFavorites:uid_42",
                "clearGameProgress"
            ]
        )
    }

    private func makeRepository(log: EventLog, reauthAccount: VisitorAccount?) -> VisitorAccountRepositoryImpl {
        return VisitorAccountRepositoryImpl(
            accountDataSource: StubAccountDataSource(log: log, reauthAccount: reauthAccount),
            favoritesLocalDataSource: StubFavoritesLocalDataSource(log: log),
            favoritesRemoteDataSource: StubFavoritesRemoteDataSource(),
            accountIndexDataSource: StubAccountIndexDataSource(log: log),
            cleanupDataSource: StubCleanupDataSource(log: log),
            gameProgressLocalDataSource: StubGameProgressLocalDataSource(log: log)
        )
    }

    private final class EventLog {
        var events: [String] = []
    }

    private final class StubAccountDataSource: GoogleAccountDataSource {
        private let log: EventLog
        private let reauthAccount: VisitorAccount?

        init(log: EventLog, reauthAccount: VisitorAccount?) {
            self.log = log
            self.reauthAccount = reauthAccount
        }

        func accountPublisher() -> AnyPublisher<VisitorAccount?, Never> {
            return Just(reauthAccount).eraseToAnyPublisher()
        }

        func currentAccount() -> VisitorAccount? {
            return reauthAccount
        }

        func signInWithGoogle(idToken: String, accessToken: String) async throws -> VisitorAccount? {
            return nil
        }

        func reauthenticateWithGoogle(idToken: String, accessToken: String) async -> VisitorAccount? {
            log.events.append("reauth")
            return reauthAccount
        }

        func deleteCurrentUser() async throws {
            log.events.append("deleteAuth")
        }

        func confirmSwitch(_ accept: Bool) async -> VisitorAccount? {
            return nil
        }

        func signOut() throws {}
    }

    private final class StubAccountIndexDataSource: AccountIndexDataSource {
        private let log: EventLog

        init(log: EventLog) {
            self.log = log
        }

        func register(uid: String, email: String) async throws {}

        func resetRegistration() {
            log.events.append("resetIndex")
        }
    }

    private final class StubCleanupDataSource: AccountDataCleanupDataSource {
        private let log: EventLog

        init(log: EventLog) {
            self.log = log
        }

        func deleteUserData(uid: String, email: String) async throws {
            log.events.append("deleteRtdb:\(uid):\(email)")
        }
    }

    private final class StubFavoritesLocalDataSource: FavoritesLocalDataSource {
        private let log: EventLog

        init(log: EventLog) {
            self.log = log
        }

        func favoritesPublisher() -> AnyPublisher<Set<String>, Never> {
            return Just([]).eraseToAnyPublisher()
        }

        func archived() -> Set<String> {
            return []
        }

        func cached(uid: String) -> Set<String> {
            return []
        }

        func cache(_ values: Set<String>, uid: String) {}

        func favorites() -> Set<String> {
            return []
        }

        func set(veteranId: String, isFavorite: Bool) {}

        func clearForAccount(uid: String) {
            log.events.append("clearFavorites:\(uid)")
        }
    }

    private final class StubFavoritesRemoteDataSource: FavoritesRemoteDataSource {
        func favoritesPublisher(uid: String) -> AnyPublisher<Set<String>, Error> {
            return Just([]).setFailureType(to: Error.self).eraseToAnyPublisher()
        }

        func set(uid: String, veteranId: String, isFavorite: Bool) async throws {}

        func addAll(uid: String, veteranIds: Set<String>) async throws {}
    }

    private final class StubGameProgressLocalDataSource: GameProgressLocalDataSource {
        private let log: EventLog

        init(log: EventLog) {
            self.log = log
        }

        func progressPublisher() -> AnyPublisher<GameProgress, Never> {
            return Just(GameProgress()).eraseToAnyPublisher()
        }

        func read() -> GameProgress {
            return GameProgress()
        }

        func mergeAndSave(_ incoming: GameProgress) -> GameProgress {
            return incoming
        }

        func clear() {
            log.events.append("clearGameProgress")
        }
    }
}
