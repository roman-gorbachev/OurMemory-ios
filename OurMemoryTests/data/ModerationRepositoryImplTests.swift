import XCTest
@testable import OurMemory

final class ModerationRepositoryImplTests: XCTestCase {
    func testPendingGoFirstNewestOnTopAndBrokenRecordsAreDropped() async throws {
        let repository = ModerationRepositoryImpl(
            dataSource: FakeModerationDataSource(items: [
                SubmissionDto(id: "approved", status: SubmissionStatusValues.approved, createdAt: 5),
                SubmissionDto(id: "", status: SubmissionStatusValues.pending, createdAt: 9),
                SubmissionDto(id: "old", status: SubmissionStatusValues.pending, createdAt: 1),
                SubmissionDto(id: "new", status: SubmissionStatusValues.pending, createdAt: 3)
            ]),
            veteransRepository: FakeVeteransRepository()
        )
        let submissions = try await repository.submissionsPublisher().firstValue()
        XCTAssertEqual(submissions.map(\.id), ["new", "old", "approved"])
        XCTAssertEqual(submissions.last?.status, .approved)
    }

    func testApprovalRefreshesVeteransCache() async throws {
        let dataSource = FakeModerationDataSource()
        let veterans = FakeVeteransRepository()
        let repository = ModerationRepositoryImpl(dataSource: dataSource, veteransRepository: veterans)
        let approval = SubmissionApproval(
            submission: Submission(id: "s1", veteranId: "10", text: "", contact: "", photoPaths: [], status: .pending, createdAt: 0),
            editedText: "Текст",
            approvedPhotoUrls: [],
            photoCaption: ""
        )
        try await repository.approve(approval)
        XCTAssertEqual(dataSource.approvals, [approval])
        XCTAssertEqual(veterans.invalidations, 1)
    }

    func testUnavailablePhotoKeepsOtherPositions() async throws {
        let source = FakeModerationDataSource()
        source.unavailable = ["missing"]
        let repository = ModerationRepositoryImpl(dataSource: source, veteransRepository: FakeVeteransRepository())
        let urls = try await repository.resolvePhotoUrls(["a", "missing", "a"])
        XCTAssertEqual(urls, ["https://storage/a", "", "https://storage/a"])
    }

    func testSingleRequestAndRemoval() async throws {
        let source = FakeModerationDataSource(items: [SubmissionDto(id: "a"), SubmissionDto(id: "b")])
        let repository = ModerationRepositoryImpl(dataSource: source, veteransRepository: FakeVeteransRepository())
        let item = try await repository.submissionPublisher(id: "b").firstValue()
        XCTAssertEqual(item?.id, "b")
        source.items.send([])
        let removed = try await repository.submissionPublisher(id: "b").firstValue()
        XCTAssertNil(removed)
    }

    func testPhotoPathsResolveInOrder() async throws {
        let repository = ModerationRepositoryImpl(dataSource: FakeModerationDataSource(), veteransRepository: FakeVeteransRepository())
        let urls = try await repository.resolvePhotoUrls(["a.jpg", "b.jpg"])
        XCTAssertEqual(urls, ["https://storage/a.jpg", "https://storage/b.jpg"])
    }
}
