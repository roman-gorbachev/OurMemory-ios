import XCTest
@testable import OurMemory

final class StopSourcesTests: XCTestCase {
    func testReorderedAndNewStops() throws {
        XCTAssertEqual(try StopSources.rebase(["a", "b"], ["b", "a"], [0, nil, 1]), [1, nil, 0])
    }

    func testAmbiguousOrDeletedStops() {
        XCTAssertThrowsError(try StopSources.rebase(["a", "b"], ["a", "a"], [0]))
        XCTAssertThrowsError(try StopSources.rebase(["a", "b"], ["b"], [0]))
    }
}
