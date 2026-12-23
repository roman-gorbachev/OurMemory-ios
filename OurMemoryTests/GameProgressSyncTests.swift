import Combine
import XCTest
@testable import OurMemory

@MainActor
final class GameProgressSyncTests: XCTestCase {
    private static let uid = "user_123"
    private static let awardPoints = 10
    private static let routeQrPoints = 40
    private static let dailyPoints = 50

    func testReconcilesLocalAndRemoteProgressOnSignIn() async throws {
        let local = FakeGameProgressLocalDataSource(
            initial: GameProgress(
                awardScores: ["award_01": Self.awardPoints],
                completedDailies: ["2026-05-01"],
                totalScore: Self.awardPoints + Self.dailyPoints
            )
        )
        let remote = FakeGameProgressRemoteDataSource(
            initial: GameProgress(
                routeStopScores: ["route_1_stop_1": Self.routeQrPoints],
                completedDailies: ["2026-05-01", "2026-05-02"],
                totalScore: Self.routeQrPoints + Self.dailyPoints * 2
            )
        )
        let account = FakeSyncAccountDataSource(
            account: VisitorAccount(uid: Self.uid, name: "Tester", email: "test@example.com", photoUrl: "")
        )
        let repository = GameProgressRepositoryImpl(
            localDataSource: local,
            remoteDataSource: remote,
            accountDataSource: account
        )

        let expectedTotal = Self.awardPoints + Self.routeQrPoints + Self.dailyPoints * 2
        try await Task.sleep(nanoseconds: 50_000_000)

        let synced = repository.currentProgress()
        XCTAssertEqual(synced.awardScores["award_01"], Self.awardPoints)
        XCTAssertEqual(synced.routeStopScores["route_1_stop_1"], Self.routeQrPoints)
        XCTAssertEqual(Set(synced.completedDailies), Set(["2026-05-01", "2026-05-02"]))
        XCTAssertEqual(synced.totalScore, expectedTotal)
        XCTAssertEqual(remote.lastWritten?.totalScore, expectedTotal)
    }
}

private final class FakeGameProgressLocalDataSource: GameProgressLocalDataSource {
    private let subject: CurrentValueSubject<GameProgress, Never>

    init(initial: GameProgress) {
        self.subject = CurrentValueSubject(initial)
    }

    func progressPublisher() -> AnyPublisher<GameProgress, Never> {
        return subject.eraseToAnyPublisher()
    }

    func read() -> GameProgress {
        return subject.value
    }

    func mergeAndSave(_ incoming: GameProgress) -> GameProgress {
        let merged = GameProgressMerger.merge(subject.value, incoming)
        subject.send(merged)
        return merged
    }

    func clear() {
        subject.send(GameProgress())
    }
}

private final class FakeGameProgressRemoteDataSource: GameProgressRemoteDataSource {
    private let subject: CurrentValueSubject<GameProgress?, Error>
    private(set) var lastWritten: GameProgress?

    init(initial: GameProgress?) {
        self.subject = CurrentValueSubject(initial)
    }

    func progressPublisher(uid: String) -> AnyPublisher<GameProgress?, Error> {
        return subject.eraseToAnyPublisher()
    }

    func read(uid: String) async throws -> GameProgress? {
        return subject.value
    }

    func write(uid: String, progress: GameProgress) async throws {
        lastWritten = progress
        subject.send(progress)
    }
}

private final class FakeSyncAccountDataSource: GoogleAccountDataSource {
    private let subject: CurrentValueSubject<VisitorAccount?, Never>

    init(account: VisitorAccount?) {
        self.subject = CurrentValueSubject(account)
    }

    func accountPublisher() -> AnyPublisher<VisitorAccount?, Never> {
        return subject.eraseToAnyPublisher()
    }

    func currentAccount() -> VisitorAccount? {
        return subject.value
    }

    func signInWithGoogle(idToken: String, accessToken: String) async throws -> VisitorAccount? {
        return subject.value
    }

    func reauthenticateWithGoogle(idToken: String, accessToken: String) async -> VisitorAccount? {
        return subject.value
    }

    func deleteCurrentUser() async throws {}

    func confirmSwitch(_ accept: Bool) async -> VisitorAccount? {
        return subject.value
    }

    func signOut() throws {
        subject.send(nil)
    }
}
