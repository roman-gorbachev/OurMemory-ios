import XCTest
@testable import OurMemory

@MainActor
final class AuditStorageTests: XCTestCase {
    private let suite = UUID().uuidString

    private func isolatedDefaults() throws -> UserDefaults {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        addTeardownBlock { [suite] in UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }
        return defaults
    }

    func testArchiveAndAccountsStaySeparate() throws {
        let defaults = try isolatedDefaults()
        defaults.set(["old"], forKey: "favorite_veterans")
        let store = FavoritesLocalDataSourceImpl(preferences: PreferencesStore(defaults: defaults))
        store.set(veteranId: "guest", isFavorite: true)
        store.cache(["one"], uid: "a")
        store.cache(["two"], uid: "b")
        XCTAssertEqual(store.archived(), ["old"])
        XCTAssertEqual(store.favorites(), ["guest"])
        XCTAssertEqual(store.cached(uid: "a"), ["one"])
        XCTAssertEqual(store.cached(uid: "b"), ["two"])
        XCTAssertTrue(store.cached(uid: "c").isEmpty)
    }

    func testSeenVersionIsScopedToAccountAndKind() throws {
        let defaults = try isolatedDefaults()
        let seen = RequestsSeenLocalDataSource(preferences: PreferencesStore(defaults: defaults))
        func request(_ kind: RequestKind, _ version: Int64) -> MyRequest {
            return MyRequest(id: "same", kind: kind, veteranId: "", text: "", status: .reviewed, reply: "", createdAt: 0, reviewedAt: version)
        }
        let item = request(.feedback, 5)
        seen.mark(uid: "a", requests: [item])
        XCTAssertEqual(seen.count(uid: "a", requests: [item]), 0)
        XCTAssertEqual(seen.count(uid: "b", requests: [item]), 1)
        XCTAssertEqual(seen.count(uid: "a", requests: [request(.submission, 5)]), 1)
        XCTAssertEqual(seen.count(uid: "a", requests: [request(.feedback, 6)]), 1)
    }

    func testReviewSurvivesRestart() throws {
        let defaults = try isolatedDefaults()
        let operation = PendingReviews(defaults: defaults).operation(uid: "a", id: "s", decision: "private")
        let restored = PendingReviews(defaults: defaults)
        XCTAssertEqual(restored.operation(uid: "a", id: "s", decision: "private"), operation)
        XCTAssertFalse(String(describing: defaults.persistentDomain(forName: suite)).contains("private"))
        restored.finish(id: "s", operation: operation)
        XCTAssertNotEqual(restored.operation(uid: "a", id: "s", decision: "private"), operation)
    }

    func testProgressKeepsArchive() throws {
        let defaults = try isolatedDefaults()
        defaults.set(["1"], forKey: "tour_progress_t")
        let repository = TourProgressRepositoryImpl(preferences: PreferencesStore(defaults: defaults))
        XCTAssertEqual(repository.legacy("t"), [1])
        repository.migrate("t", keys: Set(TourStopKey.keys(["a"])))
        XCTAssertNil(repository.legacy("t"))
        repository.reset(tourId: "t")
        XCTAssertNil(repository.legacy("t"))
        XCTAssertEqual(defaults.stringArray(forKey: "tour_progress_t"), ["1"])
    }
}
