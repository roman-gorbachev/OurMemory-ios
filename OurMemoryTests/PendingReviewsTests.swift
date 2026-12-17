import XCTest
@testable import OurMemory

final class PendingReviewsTests: XCTestCase {
    @MainActor
    func testInterleavedReviewsAndAccountChange() {
        let name = UUID().uuidString
        guard let defaults = UserDefaults(suiteName: name) else { return XCTFail() }
        defer { defaults.removePersistentDomain(forName: name) }
        let pending = PendingReviews(defaults: defaults)
        let first = pending.operation(uid: "alice", id: "a", decision: "yes")
        XCTAssertNotEqual(first, pending.operation(uid: "alice", id: "b", decision: "yes"))
        XCTAssertEqual(first, pending.operation(uid: "alice", id: "a", decision: "yes"))
        let changed = pending.operation(uid: "alice", id: "a", decision: "no")
        XCTAssertNotEqual(first, changed)
        pending.finish(id: "a", operation: first)
        XCTAssertEqual(changed, pending.operation(uid: "alice", id: "a", decision: "no"))
        XCTAssertNotEqual(changed, pending.operation(uid: "bob", id: "a", decision: "no"))
    }
}
