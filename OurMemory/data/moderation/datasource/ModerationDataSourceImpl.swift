import Combine
import FirebaseAuth
import FirebaseDatabase
import FirebaseStorage
import Foundation

final class ModerationDataSourceImpl: ModerationDataSource {
    private static let veteransInfoField = "veteransInfo"
    private static let firebaseErrorDomain = "com.firebase"
    private static let permissionDeniedCode = 1

    private let auth: Auth
    private let storage: Storage
    private let root: DatabaseReference
    private let submissionsReference: DatabaseReference

    init(auth: Auth, storage: Storage, root: DatabaseReference) {
        self.auth = auth
        self.storage = storage
        self.root = root
        submissionsReference = root.child(DatabaseNodes.submissions)
    }

    var reviewerUid: String? { return auth.currentUser?.uid }

    func veteranName(id: String) async throws -> String {
        guard FirebaseKeyValidator.isValid(id) else { throw CocoaError(.coderReadCorrupt) }
        let name = try await root.child(DatabaseNodes.veterans).child(VeteranKeys.forId(id)).child("name").getData()
        return name.value as? String ?? id
    }

    func submissionPublisher(id: String) -> AnyPublisher<SubmissionDto?, Error> {
        guard FirebaseKeyValidator.isValid(id) else {
            return Fail(error: CocoaError(.coderReadCorrupt)).eraseToAnyPublisher()
        }
        return submissionsReference.child(id).valuePublisher()
            .tryMap { snapshot -> SubmissionDto? in
                guard snapshot.exists() else { return nil }
                let dto = try snapshot.data(as: SubmissionDto.self)
                guard dto.id == snapshot.key else { throw CocoaError(.coderReadCorrupt) }
                return dto
            }.eraseToAnyPublisher()
    }

    func submissionsPublisher() -> AnyPublisher<[SubmissionDto], Error> {
        return submissionsReference.valuePublisher()
            .map { return $0.childrenAs(SubmissionDto.self) }
            .eraseToAnyPublisher()
    }

    func resolvePhotoUrl(_ photoPath: String) async throws -> String {
        return try await storage.reference(withPath: photoPath).downloadURL().absoluteString
    }

    private static let maxAttempts = 3
    private let pending = PendingReviews()

    func approve(_ approval: SubmissionApproval) async throws {
        try await decide(id: approval.submission.id, reply: approval.reply, approval: approval)
    }

    func reject(submissionId: String, reply: String) async throws {
        try await decide(id: submissionId, reply: reply, approval: nil)
    }

    private func decide(id: String, reply: String, approval: SubmissionApproval?) async throws {
        guard let uid = auth.currentUser?.uid, FirebaseKeyValidator.isValid(id) else {
            throw ModerationError.permissionDenied
        }
        if let approval, !FirebaseKeyValidator.isValid(approval.submission.veteranId) { throw CocoaError(.coderReadCorrupt) }
        let fields = approval.map { item in
            return ["approve", item.submission.veteranId, item.editedText, item.photoCaption, reply] + item.approvedPhotoUrls
        } ?? ["reject", reply]
        let decision = try JSONEncoder().encode(fields).base64EncodedString()
        let operation = pending.operation(uid: uid, id: id, decision: decision)
        let submission = "\(DatabaseNodes.submissions)/\(id)"
        let receipt = "ReviewReceipts/\(id)"
        let veteran = approval.map { return "\(DatabaseNodes.veterans)/\(VeteranKeys.forId($0.submission.veteranId))" }

        func completed() async throws -> Bool {
            let current = try await root.child(submission).getData()
            if current.childSnapshot(forPath: "status").value as? String == SubmissionStatusValues.pending,
               current.childSnapshot(forPath: "id").value as? String == id,
               approval == nil || current.childSnapshot(forPath: "veteranId").value as? String == approval?.submission.veteranId {
                return false
            }
            let result = try await root.child(receipt).getData()
            guard auth.currentUser?.uid == uid else { throw ModerationError.permissionDenied }
            let status = approval == nil ? SubmissionStatusValues.rejected : SubmissionStatusValues.approved
            guard current.childSnapshot(forPath: "status").value as? String == status,
                  current.childSnapshot(forPath: "id").value as? String == id,
                  approval == nil || current.childSnapshot(forPath: "veteranId").value as? String == approval?.submission.veteranId,
                  result.childSnapshot(forPath: "reviewerUid").value as? String == uid,
                  result.childSnapshot(forPath: "operationId").value as? String == operation else {
                throw ModerationError.alreadyReviewed
            }
            return true
        }

        func version() async throws -> Int {
            guard let veteran else { return 0 }
            let snapshot = try await root.child("EditVersions/\(veteran)").getData()
            return try EditVersion.parse(snapshot.value)
        }

        for _ in 0..<Self.maxAttempts {
            if try await completed() { pending.finish(id: id, operation: operation); return }
            let before = try await version()
            var updates: [String: Any]
            if let approval, let veteran {
                let card = try await root.child(veteran).getData()
                guard card.childSnapshot(forPath: "id").value as? String == approval.submission.veteranId else {
                    throw ModerationError.veteranNotFound(approval.submission.veteranId)
                }
                guard try await version() == before else { continue }
                let info = card.childSnapshot(forPath: Self.veteransInfoField)
                guard !info.exists() || info.value is [String] else { throw CocoaError(.coderReadCorrupt) }
                updates = ApprovalUpdates.updates(
                    for: approval,
                    currentInfo: card.childSnapshot(forPath: Self.veteransInfoField).childStrings,
                    reviewer: "",
                    reviewedAt: ServerValue.timestamp()
                )
                updates["EditVersions/\(veteran)"] = before + 1
            } else {
                updates = [
                    "\(submission)/status": SubmissionStatusValues.rejected,
                    "\(submission)/reviewedBy": "",
                    "\(submission)/reviewedAt": ServerValue.timestamp(),
                    "\(submission)/reply": reply.trimmingCharacters(in: .whitespacesAndNewlines)
                ]
            }
            guard auth.currentUser?.uid == uid else { throw ModerationError.permissionDenied }
            updates[receipt] = ["reviewerUid": uid, "operationId": operation]
            do {
                try await updateOrThrow(root, updates)
                pending.finish(id: id, operation: operation)
                return
            } catch {
                try Task.checkCancellation()
                if try await completed() { pending.finish(id: id, operation: operation); return }
                if try await version() <= before { throw error }
            }
        }
        throw ModerationError.concurrentEdits
    }

    private func updateOrThrow(_ reference: DatabaseReference, _ updates: [String: Any]) async throws {
        do {
            try await reference.updateChildValues(updates)
        } catch let error as NSError where error.domain == Self.firebaseErrorDomain && error.code == Self.permissionDeniedCode {
            throw ModerationError.permissionDenied
        }
    }
}
