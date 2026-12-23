import Combine
import XCTest
@testable import OurMemory

@MainActor
final class AuditSessionTests: XCTestCase {
    private final class Session: GoogleAccountDataSource, FavoritesRemoteDataSource, MyRequestsDataSource {
        let account = CurrentValueSubject<VisitorAccount?, Never>(nil)
        let a = PassthroughSubject<Set<String>, Error>()
        let b = PassthroughSubject<Set<String>, Error>()
        var replies = PassthroughSubject<[FeedbackDto], Error>()
        var imports: [String: Set<String>] = [:]
        var observers = 0
        var conflict = false
        var exitDenied = false

        func accountPublisher() -> AnyPublisher<VisitorAccount?, Never> { return account.eraseToAnyPublisher() }
        func currentAccount() -> VisitorAccount? { return account.value }
        func signOut() throws {
            if exitDenied { throw CocoaError(.fileWriteNoPermission) }
            account.send(nil)
        }

        func signInWithGoogle(idToken: String, accessToken: String) async throws -> VisitorAccount? {
            if conflict { throw CancellationError() }
            account.send(VisitorAccount(uid: "a"))
            return account.value
        }

        func reauthenticateWithGoogle(idToken: String, accessToken: String) async -> VisitorAccount? {
            return account.value
        }

        func deleteCurrentUser() async throws {
            account.send(nil)
        }

        func confirmSwitch(_ accept: Bool) async -> VisitorAccount? {
            guard conflict else { return nil }
            conflict = false
            guard accept else { return nil }
            account.send(VisitorAccount(uid: "a"))
            return account.value
        }

        func favoritesPublisher(uid: String) -> AnyPublisher<Set<String>, Error> {
            return (uid == "a" ? a : b).eraseToAnyPublisher()
        }

        func set(uid: String, veteranId: String, isFavorite: Bool) async throws {
            throw URLError(.notConnectedToInternet)
        }

        func addAll(uid: String, veteranIds: Set<String>) async throws {
            imports[uid, default: []].formUnion(veteranIds)
        }

        func currentUidPublisher() -> AnyPublisher<String?, Never> {
            return account.map { return $0?.uid }.eraseToAnyPublisher()
        }

        func submissionsPublisher(authorUid: String) -> AnyPublisher<[SubmissionDto], Error> {
            return CurrentValueSubject<[SubmissionDto], Error>([]).handleEvents(
                receiveSubscription: { [weak self] _ in self?.observers += 1 },
                receiveCancel: { [weak self] in self?.observers -= 1 }
            ).eraseToAnyPublisher()
        }

        func feedbackPublisher(authorUid: String) -> AnyPublisher<[FeedbackDto], Error> {
            return replies.handleEvents(
                receiveSubscription: { [weak self] _ in self?.observers += 1 },
                receiveCancel: { [weak self] in self?.observers -= 1 }
            ).eraseToAnyPublisher()
        }
    }

    private func preferences() throws -> PreferencesStore {
        let name = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        addTeardownBlock { UserDefaults(suiteName: name)?.removePersistentDomain(forName: name) }
        return PreferencesStore(defaults: defaults)
    }

    func testSwitchDropsPriorAccountAndUsesOnlyOwnerCache() throws {
        let source = Session()
        let local = FavoritesLocalDataSourceImpl(preferences: try preferences())
        local.set(veteranId: "1", isFavorite: true)
        let repo = FavoritesRepositoryImpl(localDataSource: local, remoteDataSource: source, accountDataSource: source)
        var current = Set<String>()
        let token = repo.favoritesPublisher().sink { current = $0 }
        defer { token.cancel() }
        XCTAssertEqual(current, ["1"])
        source.account.send(VisitorAccount(uid: "a"))
        source.a.send(["2"])
        XCTAssertEqual(current, ["2"])
        source.account.send(VisitorAccount(uid: "b"))
        XCTAssertTrue(current.isEmpty)
        source.a.send(["3"])
        XCTAssertTrue(current.isEmpty)
        source.b.send(["4"])
        source.b.send(completion: .failure(URLError(.notConnectedToInternet)))
        XCTAssertEqual(current, ["4"])
        try source.signOut()
        XCTAssertEqual(current, ["1"])
        source.account.send(VisitorAccount(uid: "a"))
        XCTAssertEqual(current, ["2"])
    }

    func testLoginRequiresExplicitImport() async throws {
        let source = Session()
        let local = FavoritesLocalDataSourceImpl(preferences: try preferences())
        local.set(veteranId: "1", isFavorite: true)
        let repo = VisitorAccountRepositoryImpl(accountDataSource: source, favoritesLocalDataSource: local, favoritesRemoteDataSource: source)
        let result = await repo.signInWithGoogle(idToken: "demo", accessToken: "demo")
        XCTAssertEqual(result, .success)
        XCTAssertTrue(source.imports.isEmpty)
        try await repo.importFavorites(["1", "2"], uid: "a")
        XCTAssertEqual(source.imports["a"], ["1"])
    }

    func testGuestConflictCancellationConfirmationAndDeniedExit() async throws {
        let source = Session()
        let local = FavoritesLocalDataSourceImpl(preferences: try preferences())
        local.set(veteranId: "1", isFavorite: true)
        let repo = VisitorAccountRepositoryImpl(accountDataSource: source, favoritesLocalDataSource: local, favoritesRemoteDataSource: source)
        for accept in [false, true] {
            source.conflict = true
            let result = await repo.signInWithGoogle(idToken: "demo", accessToken: "demo")
            XCTAssertEqual(result, .confirmationRequired)
            XCTAssertNil(source.currentAccount())
            let switched = await repo.confirmSwitch(accept)
            XCTAssertEqual(switched, accept)
            XCTAssertEqual(source.currentAccount()?.uid, accept ? "a" : nil)
            XCTAssertTrue(source.imports.isEmpty)
            XCTAssertEqual(local.favorites(), ["1"])
        }
        source.exitDenied = true
        XCTAssertThrowsError(try repo.signOut())
        XCTAssertEqual(source.currentAccount()?.uid, "a")
        source.exitDenied = false
        try repo.signOut()
        XCTAssertNil(source.currentAccount())
    }

    func testRetryResumesExistingSubscription() throws {
        let source = Session()
        let repo = MyRequestsRepositoryImpl(dataSource: source, seenDataSource: RequestsSeenLocalDataSource(preferences: try preferences()))
        var state = RequestsState.loading
        let observation = repo.statePublisher().sink { state = $0 }
        defer { observation.cancel() }
        source.account.send(VisitorAccount(uid: "a"))
        source.replies.send(completion: .failure(URLError(.notConnectedToInternet)))
        XCTAssertEqual(state, .failed)
        source.replies = PassthroughSubject()
        repo.retry()
        XCTAssertEqual(state, .loading)
        source.replies.send([])
        XCTAssertEqual(state, .loaded([]))
        repo.retry()
        XCTAssertEqual(state, .loaded([]))
    }

    func testBadgeAndListShareObservers() throws {
        let source = Session()
        let repo = MyRequestsRepositoryImpl(dataSource: source, seenDataSource: RequestsSeenLocalDataSource(preferences: try preferences()))
        var count = 0
        var items: [MyRequest] = []
        let badge = repo.unseenCountPublisher().sink { count = $0 }
        let list = repo.statePublisher().sink { state in
            if case .loaded(let result) = state { items = result } else { items = [] }
        }
        defer { badge.cancel(); list.cancel() }
        source.account.send(VisitorAccount(uid: "a"))
        XCTAssertEqual(source.observers, 2)
        source.replies.send([FeedbackDto(id: "1", reviewedAt: 6)])
        XCTAssertEqual(count, 1)
        repo.markSeen(items)
        XCTAssertEqual(count, 0)
        source.account.send(VisitorAccount(uid: "b"))
        XCTAssertEqual(source.observers, 2)
        XCTAssertTrue(items.isEmpty)
        source.replies.send([FeedbackDto(id: "1", reviewedAt: 6)])
        XCTAssertEqual(count, 1)
        try source.signOut()
        XCTAssertEqual(source.observers, 0)
    }
}
