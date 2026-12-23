import CryptoKit
import XCTest
@testable import OurMemory

final class GameBundleIntegrityTests: XCTestCase {
    private static let manifestFileName = "manifest.json"

    func testVerifiesBundledGameManifestAndFileHashes() throws {
        let bundleDir = try XCTUnwrap(
            Bundle.main.url(forResource: GameBridgeProtocol.bundleFolderName, withExtension: nil)
        )
        let manifestUrl = bundleDir.appendingPathComponent(Self.manifestFileName)
        let manifestData = try Data(contentsOf: manifestUrl)
        let manifest = try JSONDecoder().decode(BundleManifest.self, from: manifestData)
        XCTAssertEqual(manifest.protocolVersion, GameBridgeProtocol.protocolVersion)
        XCTAssertFalse(manifest.files.isEmpty)

        let sortedEntries = manifest.files.sorted { return $0.key < $1.key }
        for (relativePath, expectedHash) in sortedEntries {
            let fileUrl = bundleDir.appendingPathComponent(relativePath)
            let data = try Data(contentsOf: fileUrl)
            XCTAssertEqual(sha256Hex(data), expectedHash, relativePath)
        }
        let summary = sortedEntries.map { return "\($0.key):\($0.value)" }.joined(separator: "\n")
        XCTAssertEqual(sha256Hex(Data(summary.utf8)), manifest.bundleHash)
    }

    func testParsesBundledRouteQuestsWithNonEmptyFields() throws {
        let bundleDir = try XCTUnwrap(
            Bundle.main.url(forResource: GameBridgeProtocol.bundleFolderName, withExtension: nil)
        )
        let routes = RouteQuestsLocalDataSourceImpl(rootDirectory: bundleDir).loadRoutes()
        XCTAssertEqual(routes.count, 2)
        for route in routes {
            XCTAssertFalse(route.titleRu.isEmpty)
            XCTAssertFalse(route.titleBe.isEmpty)
            XCTAssertEqual(route.stops.count, 5)
            for stop in route.stops {
                XCTAssertFalse(stop.titleRu.isEmpty)
                XCTAssertFalse(stop.titleBe.isEmpty)
                XCTAssertFalse(stop.storyRu.isEmpty)
                XCTAssertFalse(stop.questionRu.isEmpty)
                XCTAssertEqual(stop.optionsRu.count, 3)
                XCTAssertEqual(stop.optionsBe.count, 3)
            }
        }
    }

    private func sha256Hex(_ data: Data) -> String {
        let digest = SHA256.hash(data: data)
        return digest.map { return String(format: "%02x", $0) }.joined()
    }

    private struct BundleManifest: Decodable {
        let protocolVersion: Int
        let bundleVersion: String
        let bundleHash: String
        let files: [String: String]
    }
}
