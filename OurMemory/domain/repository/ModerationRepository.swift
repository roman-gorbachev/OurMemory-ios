import Combine
import Foundation

protocol ModerationRepository: AnyObject {
    var reviewerUid: String? { get }
    func veteranName(id: String) async throws -> String

    func submissionPublisher(id: String) -> AnyPublisher<Submission?, Error>
    func submissionsPublisher() -> AnyPublisher<[Submission], Error>
    func resolvePhotoUrls(_ photoPaths: [String]) async throws -> [String]
    func approve(_ approval: SubmissionApproval) async throws
    func reject(submissionId: String, reply: String) async throws
}

extension ModerationRepository {
    var reviewerUid: String? { return nil }
}
