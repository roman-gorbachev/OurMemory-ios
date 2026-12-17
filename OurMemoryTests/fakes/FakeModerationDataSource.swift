import Combine
import Foundation
@testable import OurMemory

final class FakeModerationDataSource: ModerationDataSource {
    private static let storageUrlPrefix = "https://storage/"

    var reviewerUid: String? = "admin"
    var unavailable = Set<String>()
    let items: CurrentValueSubject<[SubmissionDto], Error>
    private(set) var approvals: [SubmissionApproval] = []
    private(set) var rejections: [String] = []

    init(items: [SubmissionDto] = []) {
        self.items = CurrentValueSubject(items)
    }

    func veteranName(id: String) async throws -> String { return id }

    func submissionPublisher(id: String) -> AnyPublisher<SubmissionDto?, Error> {
        return submissionsPublisher().map { items in return items.first { return $0.id == id } }.eraseToAnyPublisher()
    }

    func submissionsPublisher() -> AnyPublisher<[SubmissionDto], Error> {
        return items.eraseToAnyPublisher()
    }

    func resolvePhotoUrl(_ photoPath: String) async throws -> String {
        if unavailable.contains(photoPath) { throw URLError(.fileDoesNotExist) }
        return Self.storageUrlPrefix + photoPath
    }

    func approve(_ approval: SubmissionApproval) async throws {
        approvals.append(approval)
    }

    func reject(submissionId: String, reply: String) async throws {
        rejections.append(submissionId)
    }
}
