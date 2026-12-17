import XCTest
@testable import OurMemory

@MainActor
final class ContentCountTests: XCTestCase {
    private let reference = "https://example.test/OurMemory/Veterans"

    private func count(_ body: String, status: Int = 200) async throws -> Int {
        return try await ShallowCount.fetch(reference, token: { return "demo" }) { request in
            let url = try XCTUnwrap(request.url)
            XCTAssertEqual(url.absoluteString, self.reference + ".json?shallow=true")
            XCTAssertEqual(request.value(forHTTPHeaderField: "X-Firebase-AppCheck"), "demo")
            let response = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil))
            return (Data(body.utf8), response)
        }
    }

    func testCountsKeysAndEmptyNode() async throws {
        let items = try await count(#"{"a":true,"b":true}"#)
        let empty = try await count("null")
        XCTAssertEqual(items, 2)
        XCTAssertEqual(empty, 0)
    }

    func testServerFailuresNeverBecomeZero() async {
        for status in [401, 403, 500] {
            do {
                _ = try await count("null", status: status)
                XCTFail()
            } catch {
                XCTAssertEqual((error as? URLError)?.code, .badServerResponse)
            }
        }
    }

    func testFailedTokenDoesNotSendRequest() async {
        do {
            _ = try await ShallowCount.fetch(reference, token: { throw URLError(.notConnectedToInternet) }) { _ in
                XCTFail()
                throw URLError(.badURL)
            }
            XCTFail()
        } catch {
            XCTAssertEqual((error as? URLError)?.code, .notConnectedToInternet)
        }
    }

    func testFailedRequestCanRetry() async throws {
        var attempts = 0
        let counter = SharedContentCounter { _ in
            attempts += 1
            if attempts == 1 { throw URLError(.timedOut) }
            return 7
        }
        do {
            _ = try await counter.count("test")
            XCTFail()
        } catch {
            XCTAssertEqual((error as? URLError)?.code, .timedOut)
        }
        let result = try await counter.count("test")
        XCTAssertEqual(result, 7)
        XCTAssertEqual(attempts, 2)
    }

    func testParallelRequestsUseOneFetch() async throws {
        var attempts = 0
        let counter = SharedContentCounter { _ in
            attempts += 1
            await Task.yield()
            return 3
        }
        let requests = (0..<10).map { _ in return Task { return try await counter.count("test") } }
        for request in requests {
            let result = try await request.value
            XCTAssertEqual(result, 3)
        }
        XCTAssertEqual(attempts, 1)
    }
}
