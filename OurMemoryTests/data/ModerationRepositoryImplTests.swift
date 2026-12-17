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

#if os(iOS)
@MainActor
extension ModerationRepositoryImplTests {
    private final class DelayedAnalysis: SubmissionAnalysisRepository {
        var started = false
        var cancelled = false

        func analyze(_ input: SubmissionAnalysisInput) async throws -> SubmissionAnalysis {
            started = true
            do {
                try await Task.sleep(for: .seconds(30))
            } catch {
                cancelled = Task.isCancelled
                throw error
            }
            throw URLError(.timedOut)
        }
    }

    private func waitFor(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(5))
        while !condition() {
            if ContinuousClock.now >= deadline { throw URLError(.timedOut) }
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    func testReviewCancelsAnalysisRetriesPhotosAndRejectsChangedOwner() async throws {
        let item = SubmissionDto(id: "a", veteranId: "1", text: "original", photoPaths: ["a", "b"], status: SubmissionStatusValues.pending)
        let source = FakeModerationDataSource(items: [item])
        source.unavailable = ["b"]
        let veterans = FakeVeteransRepository()
        let analysis = DelayedAnalysis()
        let model = SubmissionReviewViewModel(
            submissionId: item.id,
            moderationRepository: ModerationRepositoryImpl(dataSource: source, veteransRepository: veterans),
            veteransRepository: veterans,
            analysisRepository: analysis
        )
        let task = Task { await model.load() }
        defer { task.cancel() }
        try await waitFor {
            guard case .success(let data) = model.submissionReviewUiState else { return false }
            return data.photos.count == item.photoPaths.count && data.photos.last?.url == ""
        }
        model.onAction(.analyze)
        try await waitFor { return analysis.started }
        model.onAction(.textChanged("updated"))
        try await waitFor { return analysis.cancelled }
        source.unavailable.removeAll()
        model.onAction(.retryPhotos)
        try await waitFor {
            guard case .success(let data) = model.submissionReviewUiState else { return false }
            return data.photos.last?.url == "https://storage/b" && data.text == "updated" && !data.isAnalyzing && data.analysis == nil
        }
        source.reviewerUid = "other"
        model.onAction(.approve)
        guard case .error = model.submissionReviewUiState else { return XCTFail() }
        XCTAssertTrue(source.approvals.isEmpty)
    }
}
#endif
