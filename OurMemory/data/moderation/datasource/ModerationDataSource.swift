import Combine
import Foundation

protocol ModerationDataSource: AnyObject {
    var reviewerUid: String? { get }
    func veteranName(id: String) async throws -> String

    func submissionPublisher(id: String) -> AnyPublisher<SubmissionDto?, Error>
    func submissionsPublisher() -> AnyPublisher<[SubmissionDto], Error>
    func resolvePhotoUrl(_ photoPath: String) async throws -> String
    func approve(_ approval: SubmissionApproval) async throws
    func reject(submissionId: String, reply: String) async throws
}

extension ModerationDataSource {
    var reviewerUid: String? { return nil }
}
