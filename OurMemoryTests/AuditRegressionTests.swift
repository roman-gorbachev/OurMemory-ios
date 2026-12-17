import XCTest
@testable import OurMemory

final class AuditRegressionTests: XCTestCase {
    func testPartialBiography() throws {
        let json = #"{"id":"12","veteransInfo":["ok",null,"other"],"translations":{"en":{"name":"Valid"},"zh":false}}"#
        let item = try JSONDecoder().decode(Veteran.self, from: Data(json.utf8))
        XCTAssertEqual(item.veteransInfo, ["ok", "other"])
        XCTAssertEqual(item.translations["en"]?.name, "Valid")
        XCTAssertNil(item.translations["zh"])
    }

    func testSparseBiography() throws {
        let json = #"{"veteransInfo":{"10":"last","2":"first","4":false}}"#
        let item = try JSONDecoder().decode(Veteran.self, from: Data(json.utf8))
        XCTAssertEqual(item.veteransInfo, ["first", "last"])
    }

    func testLinks() {
        XCTAssertEqual(VeteranLink.parseVeteranId(VeteranLink.baseUrl + "/10#bio"), "10")
        for path in ["/10%2Fphotos", "//10", "/%23", "/10//", "/%2E"] {
            XCTAssertNil(VeteranLink.parseVeteranId(VeteranLink.baseUrl + path))
        }
    }

    func testRepeatedStopsKeepDistinctKeys() {
        let keys = TourStopKey.keys(["a", "b", "a"])
        XCTAssertNotEqual(keys.first, keys.last)
        XCTAssertEqual(Set(keys), Set(TourStopKey.keys(["b", "a", "a"])))
    }

    func testMedia() {
        XCTAssertTrue(VeteranInfoFormat.isMedia("https://example.org/a|caption"))
        XCTAssertFalse(VeteranInfoFormat.isMedia("Source https://example.org"))
        XCTAssertFalse(VeteranInfoFormat.isMedia("https://example.org text"))
    }

    @MainActor
    func testPrecision() {
        let value = 53.9123456789
        XCTAssertEqual(Coordinates.latitude(from: Coordinates.text(value)), value)
    }

    @MainActor
    func testCacheExpires() async throws {
        var instant = ContinuousClock.now
        var loads = 0
        let loader = CachedLoader(now: { return instant }) {
            loads += 1
            return loads
        }
        _ = try await loader.value()
        _ = try await loader.value()
        XCTAssertEqual(loads, 1)
        instant = instant.advanced(by: .seconds(60))
        _ = try await loader.value()
        XCTAssertEqual(loads, 2)
    }
}
