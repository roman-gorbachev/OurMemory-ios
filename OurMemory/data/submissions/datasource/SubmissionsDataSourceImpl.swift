import FirebaseDatabase
import FirebaseStorage
import Foundation

final class SubmissionsDataSourceImpl: SubmissionsDataSource {
    private static let jpegType = "image/jpeg"
    private static let jpegExtension = ".jpg"

    private let anonymousSession: AnonymousSession
    private let storage: Storage
    private var pending: (owner: String, draft: SubmissionDraft, id: String, paths: [String], attempted: Bool)?
    private var sending = false
    private let root: DatabaseReference

    init(anonymousSession: AnonymousSession, storage: Storage, root: DatabaseReference) {
        self.anonymousSession = anonymousSession
        self.storage = storage
        self.root = root
    }

    func submit(_ draft: SubmissionDraft) async throws {
        guard !sending else { throw CancellationError() }
        sending = true
        defer { sending = false }
        let authorUid = try await anonymousSession.ensureSignedIn()
        let submissions = root.child(DatabaseNodes.submissions)
        if pending?.owner != authorUid || pending?.draft != draft {
            pending = (authorUid, draft, submissions.childByAutoId().key ?? UUID().uuidString, [], false)
        }
        guard let attempt = pending else { throw CancellationError() }
        let submissionId = attempt.id
        let reference = submissions.child(submissionId)
        if attempt.attempted {
            let records = try await submissions.queryOrdered(byChild: "authorUid").queryEqual(toValue: authorUid).getData()
            if records.hasChild(submissionId) {
                pending = nil
                return
            }
        }
        let metadata = StorageMetadata()
        metadata.contentType = Self.jpegType
        var photoPaths = attempt.paths
        for (index, photo) in draft.photos.enumerated().dropFirst(photoPaths.count) {
            let bytes = try await Task.detached { return try PhotoCompressor.compress(photo) }.value
            let path = "\(DatabaseNodes.root)/\(DatabaseNodes.submissions)/\(submissionId)/\(index)\(Self.jpegExtension)"
            guard anonymousSession.uid == authorUid else { throw CancellationError() }
            _ = try await storage.reference(withPath: path).putDataAsync(bytes, metadata: metadata)
            photoPaths.append(path)
            pending?.paths = photoPaths
        }
        guard anonymousSession.uid == authorUid else { throw CancellationError() }
        pending?.attempted = true
        try await reference.setValue([
            "id": submissionId,
            "authorUid": authorUid,
            "veteranId": draft.veteranId,
            "text": draft.text,
            "contact": draft.contact,
            "photoPaths": photoPaths,
            "status": SubmissionStatusValues.pending,
            "createdAt": ServerValue.timestamp()
        ])
        pending = nil
    }
}
