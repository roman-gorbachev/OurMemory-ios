import XCTest
@testable import OurMemory

final class GameBridgeProtocolTests: XCTestCase {
    private static let routeQrPoints = 40
    private static let timelineMaxPoints = 20

    func testRejectsUnsupportedProtocolVersion() {
        let raw = "{\"protocolVersion\":99,\"id\":\"w_1\",\"type\":\"web:ready\",\"payload\":{}}"
        let parsed = GameBridgeProtocol.parseIncoming(raw)
        if case .invalid(let error, let requestId) = parsed {
            XCTAssertEqual(error.code, GameBridgeProtocol.codeUnsupportedVersion)
            XCTAssertEqual(requestId, "w_1")
        } else {
            XCTFail("Expected invalid protocol version error")
        }
    }

    func testRejectsMalformedJson() {
        let parsed = GameBridgeProtocol.parseIncoming("{broken")
        if case .invalid(let error, _) = parsed {
            XCTAssertEqual(error.code, GameBridgeProtocol.codeInvalidPayload)
        } else {
            XCTFail("Expected invalid payload error")
        }
    }

    func testEnforcesOriginAndPathTraversalProtection() {
        XCTAssertTrue(GameBridgeProtocol.isAllowedOrigin(scheme: "ourmemory-game", host: "app", isMainFrame: true))
        XCTAssertFalse(GameBridgeProtocol.isAllowedOrigin(scheme: "ourmemory-game", host: "app", isMainFrame: false))
        XCTAssertFalse(GameBridgeProtocol.isAllowedOrigin(scheme: "https", host: "example.com", isMainFrame: true))
        XCTAssertTrue(GameBridgeProtocol.isAllowedNavigationUrl(URL(string: "ourmemory-game://app/game/index.html")))
        XCTAssertFalse(GameBridgeProtocol.isAllowedNavigationUrl(URL(string: "https://example.com/game/index.html")))

        let tempRoot = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("GameWebTestRoot")
        let handler = GameSchemeHandler(rootDirectory: tempRoot)
        let traversalUrl = URL(string: "ourmemory-game://app/game/../../etc/passwd")!
        XCTAssertNil(handler.resolveLocalFileUrl(for: traversalUrl))
        let validUrl = URL(string: "ourmemory-game://app/game/index.html")!
        XCTAssertNotNil(handler.resolveLocalFileUrl(for: validUrl))
    }

    func testSaveProgressMergesWithoutOverwritingRoutePoints() throws {
        let existing = GameProgress(
            routeStopScores: ["route_1_stop_0": Self.routeQrPoints],
            totalScore: Self.routeQrPoints
        )
        let raw = "{\"protocolVersion\":1,\"id\":\"w_2\",\"type\":\"web:saveProgress\",\"payload\":{\"progress\":{\"timelineScores\":{\"timeline_set_01\":20},\"completedDailies\":[]}}}"
        guard case .valid(let envelope) = GameBridgeProtocol.parseIncoming(raw) else {
            XCTFail("Expected valid envelope")
            return
        }
        let incoming = try XCTUnwrap(GameBridgeProtocol.parseSaveProgress(envelope))
        let merged = GameProgressMerger.merge(existing, incoming)
        XCTAssertEqual(merged.routeStopScores["route_1_stop_0"], Self.routeQrPoints)
        XCTAssertEqual(merged.timelineScores["timeline_set_01"], Self.timelineMaxPoints)
        XCTAssertEqual(merged.totalScore, Self.routeQrPoints + Self.timelineMaxPoints)
    }

    func testParsesRequestHeroesAndOpenVeteranPayloads() {
        let heroesRaw = "{\"protocolVersion\":1,\"id\":\"w_3\",\"type\":\"web:requestHeroes\",\"payload\":{\"veteranIds\":[\"v_1\",\"v_2\",\"\"]}}"
        guard case .valid(let heroesEnv) = GameBridgeProtocol.parseIncoming(heroesRaw) else {
            XCTFail("Expected valid heroes request")
            return
        }
        XCTAssertEqual(GameBridgeProtocol.parseRequestedVeteranIds(heroesEnv), ["v_1", "v_2"])

        let openRaw = "{\"protocolVersion\":1,\"type\":\"web:openVeteran\",\"payload\":{\"veteranId\":\"v_42\"}}"
        guard case .valid(let openEnv) = GameBridgeProtocol.parseIncoming(openRaw) else {
            XCTFail("Expected valid openVeteran message")
            return
        }
        XCTAssertEqual(GameBridgeProtocol.parseOpenVeteranId(openEnv), "v_42")
    }
}
