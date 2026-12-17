#if EMULATOR
import FirebaseAuth
import FirebaseDatabase
import FirebaseStorage
import XCTest
@testable import OurMemory

@MainActor
final class FirebaseContractTests: XCTestCase {
    private static let permissionDenied = 1
    private static let coordinates = [53.9123456789, 53.9234567891]
    private static let rounds = 20
    private static let maxBytes: Int64 = 128

    func testConcurrentBurialEditsPreserveExtrasAndPrecision() async throws {
        let first = try await FirebaseClient("admin")
        let second = try await FirebaseClient("editor")
        for round in 0..<Self.rounds {
            try await verifyBurial(first, second, coordinate: Self.coordinates[round % Self.coordinates.count])
        }
    }

    private func verifyBurial(_ first: FirebaseClient, _ second: FirebaseClient, coordinate: Double) async throws {
        let key = "Burials/b1"
        let a = first.edit()
        let b = second.edit()
        var left = try await a.open(key, type: Burial.self).0
        var right = try await b.open(key, type: Burial.self).0
        try a.baseline(left)
        try b.baseline(right)
        left.latitude = coordinate
        right.description = UUID().uuidString
        try await a.save(key, left)
        try await b.save(key, right)
        let saved = try await first.root.child(key).getData()
        XCTAssertEqual(saved.childSnapshot(forPath: "custom/original").value as? Bool, true)
        XCTAssertEqual(saved.childSnapshot(forPath: "latitude").value as? Double, coordinate)
        XCTAssertEqual(saved.childSnapshot(forPath: "description").value as? String, right.description)
    }

    func testReviewRacePublishesAtMostOnce() async throws {
        let admin = try await FirebaseClient("admin")
        let editor = try await FirebaseClient("editor")
        let visitor = try await FirebaseClient("visitor")
        for _ in 0..<Self.rounds {
            try await verifyDecision(admin, editor, visitor)
        }
    }

    private func verifyDecision(_ admin: FirebaseClient, _ editor: FirebaseClient, _ visitor: FirebaseClient) async throws {
        let message = UUID().uuidString
        let source = SubmissionsDataSourceImpl(anonymousSession: AnonymousSession(auth: visitor.auth), storage: visitor.storage, root: visitor.root)
        try await source.submit(SubmissionDraft(veteranId: "123", text: message, contact: "", photos: []))
        let all = try await admin.root.child("Submissions").getData()
        let item = try XCTUnwrap(all.childrenAs(SubmissionDto.self).first { return $0.text == message })
        let approval = SubmissionApproval(submission: item.toDomainModel(), editedText: message, approvedPhotoUrls: [], photoCaption: "")
        let approve = Task { try await admin.moderation.approve(approval) }
        let reject = Task { try await editor.moderation.reject(submissionId: item.id, reply: "") }
        let results = await [approve.result, reject.result]
        let successes = results.filter { result in
            if case .success = result { return true }
            return false
        }
        XCTAssertEqual(successes.count, 1)
        let final = try await admin.root.child("Submissions").child(item.id).getData()
        let status = final.childSnapshot(forPath: "status").value as? String
        XCTAssertTrue(status == "approved" || status == "rejected")
        XCTAssertEqual(final.childSnapshot(forPath: "reviewedBy").value as? String, "")
        let receipt = try await admin.root.child("ReviewReceipts").child(item.id).getData()
        XCTAssertEqual(receipt.childSnapshot(forPath: "reviewerUid").value as? String, status == "approved" ? admin.uid : editor.uid)
        let info = try await editor.root.child("Veterans/veteran123/veteransInfo").getData()
        XCTAssertEqual(info.childStrings.filter { return $0 == message }.count, status == "approved" ? 1 : 0)
    }

    func testFavoritesArePrivate() async throws {
        let visitor = try await FirebaseClient("visitor")
        let other = try await FirebaseClient("second")
        let source = FavoritesRemoteDataSourceImpl(root: visitor.root, editorial: VeteranEditorialDataSource(root: visitor.root))
        try await source.set(uid: visitor.uid, veteranId: "123", isFavorite: true)
        let path = "Users/" + visitor.uid + "/favorites/123"
        let current = try await visitor.root.child(path).getData()
        XCTAssertEqual(current.value as? Bool, true)
        do {
            try await other.root.child(path).removeValue()
            XCTFail()
        } catch {
            XCTAssertEqual((error as NSError).domain, "com.firebase")
            XCTAssertEqual((error as NSError).code, Self.permissionDenied)
            let after = try await visitor.root.child(path).getData()
            XCTAssertEqual(after.value as? Bool, true)
        }
    }

    func testSubmissionMetadataUpdateDenied() async throws {
        let visitor = try await FirebaseClient("visitor")
        let reference = visitor.storage.reference(withPath: "OurMemory/Submissions/" + UUID().uuidString + "/0.jpg")
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        _ = try await reference.putDataAsync(Data([0xff, 0xd8, 0xff, 0xd9]), metadata: metadata)
        metadata.customMetadata = ["test": "changed"]
        do {
            _ = try await reference.updateMetadata(metadata)
            XCTFail()
        } catch {
            XCTAssertEqual((error as NSError).code, StorageErrorCode.unauthorized.rawValue)
        }
    }

    func testSubmissionStorageIsCreateOnly() async throws {
        let visitor = try await FirebaseClient("visitor")
        let admin = try await FirebaseClient("admin")
        let path = "OurMemory/Submissions/" + UUID().uuidString + "/0.jpg"
        let reference = visitor.storage.reference(withPath: path)
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        let bytes = Data([0xff, 0xd8, 0xff, 0xd9])
        _ = try await reference.putDataAsync(bytes, metadata: metadata)
        do {
            _ = try await reference.putDataAsync(Data([0xff, 0xd8, 0x00, 0xff, 0xd9]), metadata: metadata)
            XCTFail("Storage accepted a replacement upload")
        } catch {
            XCTAssertEqual((error as NSError).code, StorageErrorCode.unauthorized.rawValue)
        }
        let stored = try await admin.storage.reference(withPath: path).data(maxSize: Self.maxBytes)
        XCTAssertEqual(bytes, stored)
    }

    func testMalformedStopTranslationSurvivesUnrelatedEdit() async throws {
        let client = try await FirebaseClient("admin")
        let key = "Tours/t1"
        let session = client.edit()
        var tour = try await session.open(key, type: Tour.self).0
        try session.baseline(tour)
        tour.title = UUID().uuidString
        try await session.save(key, tour)
        let before = try await client.root.child(key).getData()
        XCTAssertEqual(before.childSnapshot(forPath: "title").value as? String, tour.title)
        XCTAssertEqual(before.childSnapshot(forPath: "stops/0/translations/be/text").value as? Bool, false)
        XCTAssertEqual(before.childSnapshot(forPath: "stops/0/translations/extra/vendor").value as? Bool, true)
        let next = client.edit()
        var changed = try await next.open(key, type: Tour.self).0
        try next.baseline(changed)
        _ = try XCTUnwrap(changed.stops.first)
        changed.stops[0].text = UUID().uuidString
        do {
            try await next.save(key, changed, stopIndices: [0])
            XCTFail()
        } catch {
            XCTAssertEqual((error as? CocoaError)?.code, .coderReadCorrupt)
        }
        let after = try await client.root.child(key).getData()
        XCTAssertEqual(before.value as? NSDictionary, after.value as? NSDictionary)
    }

    func testChangedOwnerCannotCommitOpenDraft() async throws {
        let client = try await FirebaseClient("admin")
        let key = "Burials/b2"
        let session = client.edit()
        var burial = try await session.open(key, type: Burial.self).0
        try session.baseline(burial)
        burial.description = UUID().uuidString
        let other = try await client.auth.signIn(withEmail: "editor@example.test", password: "local-only-123")
        XCTAssertNotEqual(client.uid, other.user.uid)
        do {
            try await session.save(key, burial)
            XCTFail()
        } catch {
            XCTAssertEqual((error as? CocoaError)?.code, .fileWriteNoPermission)
        }
        let saved = try await client.root.child(key).getData()
        XCTAssertNotEqual(saved.childSnapshot(forPath: "description").value as? String, burial.description)
    }

    func testCountsAndLegacyAlias() async throws {
        let admin = try await FirebaseClient("admin")
        let count = try await ContentCountsRepository(root: admin.root).count(DatabaseNodes.veterans)
        XCTAssertEqual(count, 100)
        let canonical = try await VeteranEditorialDataSource(root: admin.root).canonicalId("legacy1")
        XCTAssertEqual(canonical, "1")
    }
}
#endif
