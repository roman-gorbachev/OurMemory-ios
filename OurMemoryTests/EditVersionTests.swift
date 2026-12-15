import XCTest
@testable import OurMemory

final class EditVersionTests: XCTestCase {
    @MainActor
    func testVersionBounds() throws {
        XCTAssertEqual(try EditVersion.parse(nil), 0)
        XCTAssertEqual(try EditVersion.parse(NSNull()), 0)
        XCTAssertEqual(try EditVersion.parse(4.0), 4)
        XCTAssertEqual(try EditVersion.parse(9_007_199_254_740_990), 9_007_199_254_740_990)
        for value in [-1, 1.5, true, "3", 9_007_199_254_740_991] as [Any] {
            XCTAssertThrowsError(try EditVersion.parse(value))
        }
    }
}
