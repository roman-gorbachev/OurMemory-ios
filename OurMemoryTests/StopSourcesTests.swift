import XCTest
@testable import OurMemory

final class StopSourcesTests: XCTestCase {
    func testMalformedKnownFieldsBlockEditing() {
        let languages: Set<String> = ["ru", "en"]
        for value: Any in [42, ["en": false], ["en": ["audioUrl": 5]], ["en": ["text": ["a"]]]] {
            XCTAssertFalse(StopSources.canEdit(["burialId": "a", "translations": value], languages: languages))
        }
        XCTAssertFalse(StopSources.canEdit(["burialId": "a", "text": 1], languages: languages))
        XCTAssertTrue(StopSources.canEdit(["burialId": "a", "translations": ["unknown": 42]], languages: languages))
    }

    func testReorderedAndNewStops() throws {
        XCTAssertEqual(try StopSources.rebase(["a", "b"], ["b", "a"], [0, nil, 1]), [1, nil, 0])
    }

    func testAmbiguousOrDeletedStops() {
        XCTAssertThrowsError(try StopSources.rebase(["a", "b"], ["a", "a"], [0]))
        XCTAssertThrowsError(try StopSources.rebase(["a", "b"], ["b"], [0]))
    }
}
