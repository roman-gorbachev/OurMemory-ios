import XCTest
@testable import OurMemory

@MainActor
final class DraftMediaTests: XCTestCase {
    private final class Uploads: MediaRepository {
        var count = 0
        var fail = false

        func uploadPhoto(_ imageData: Data, folder: String) async throws -> String {
            count += 1
            if fail { throw URLError(.timedOut) }
            return "https://example.org/photo"
        }

        func uploadAudio(fileURL: URL, folder: String) async throws -> String {
            return "https://example.org/audio"
        }
    }

    func testSaveRetryReusesSuccessfulPhoto() async throws {
        let store = DraftMediaStore()
        let uploads = Uploads()
        let token = try store.photo(Data([1]))
        XCTAssertEqual(uploads.count, 0)
        let first = try await store.resolve(token, using: uploads, folder: "test")
        let second = try await store.resolve(token, using: uploads, folder: "test")
        XCTAssertEqual(first, second)
        XCTAssertEqual(uploads.count, 1)
        let file = try XCTUnwrap(URL(string: token))
        store.retain([])
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testFailedUploadKeepsFileAndRetries() async throws {
        let store = DraftMediaStore()
        let uploads = Uploads()
        let token = try store.photo(Data([1]))
        uploads.fail = true
        do {
            _ = try await store.resolve(token, using: uploads, folder: "test")
            XCTFail()
        } catch {
            XCTAssertTrue(FileManager.default.fileExists(atPath: try XCTUnwrap(URL(string: token)).path))
        }
        uploads.fail = false
        _ = try await store.resolve(token, using: uploads, folder: "test")
        XCTAssertEqual(uploads.count, 2)
    }

    func testRemovingAudioDoesNotRemoveOriginal() throws { try checkAudioRemoval() }

    private func checkAudioRemoval() throws {
        let original = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data([1]).write(to: original)
        defer { try? FileManager.default.removeItem(at: original) }
        let copy = try AudioFileCopier.temporaryCopy(of: original)
        let store = DraftMediaStore()
        _ = store.add({ _, _ in return "" }, copy: copy)
        store.retain([])
        XCTAssertFalse(FileManager.default.fileExists(atPath: copy.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: original.path))
    }
}

#if os(iOS)
extension DraftMediaTests {
    private static let cycles = 2
    private static let switches = 20
    private static let cancellations = 10

    func testPlayerAndDraftReleaseAcrossRepeatedCycles() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "veteran_bio_10", withExtension: "mp3"))
        for _ in 0..<Self.cycles {
            weak var released: AudioPlayer?
            autoreleasepool {
                let player = AudioPlayer()
                released = player
                let repository = AudioRepository(player: player)
                for index in 0..<Self.switches {
                    let id = String(index)
                    repository.play(AudioItem(id: id, url: url, title: id))
                    repository.pause()
                    XCTAssertEqual(player.state.currentAudio?.id, id)
                    repository.release()
                    XCTAssertNil(player.state.currentAudio)
                }
            }
            XCTAssertNil(released)
            for _ in 0..<Self.cancellations {
                try checkAudioRemoval()
            }
        }
    }
}
#endif
