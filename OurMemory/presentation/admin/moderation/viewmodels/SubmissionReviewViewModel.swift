import Foundation

@Observable
final class SubmissionReviewViewModel {
    private(set) var submissionReviewUiState = SubmissionReviewUiState.loading

    @ObservationIgnored private let reviewerUid: String?
    @ObservationIgnored private let submissionId: String
    @ObservationIgnored private let moderationRepository: ModerationRepository
    @ObservationIgnored private let veteransRepository: VeteransRepository
    @ObservationIgnored private let analysisRepository: SubmissionAnalysisRepository
    @ObservationIgnored private var submission: Submission?
    @ObservationIgnored private var veteranName = ""
    @ObservationIgnored private var photoTask: Task<Void, Never>?
    @ObservationIgnored private var photoUrls: [String] = []
    @ObservationIgnored private var editedText: String?
    @ObservationIgnored private var reply: String?
    @ObservationIgnored private var deselectedIndices = Set<Int>()
    @ObservationIgnored private var isProcessing = false
    @ObservationIgnored private var failure: ReviewFailure?
    @ObservationIgnored private var isFinished = false
    @ObservationIgnored private var analysis: SubmissionAnalysis?
    @ObservationIgnored private var isAnalyzing = false
    @ObservationIgnored private var analysisFailed = false

    init(
        submissionId: String,
        moderationRepository: ModerationRepository,
        veteransRepository: VeteransRepository,
        analysisRepository: SubmissionAnalysisRepository
    ) {
        self.reviewerUid = moderationRepository.reviewerUid
        self.submissionId = submissionId
        self.moderationRepository = moderationRepository
        self.veteransRepository = veteransRepository
        self.analysisRepository = analysisRepository
    }

    func load() async {
        defer { photoTask?.cancel() }
        do {
            for try await loaded in moderationRepository.submissionPublisher(id: submissionId).values {
                guard let loaded, reviewerUid != nil, reviewerUid == moderationRepository.reviewerUid else {
                    submission = nil
                    photoTask?.cancel()
                    submissionReviewUiState = .error
                    return
                }
                let changed = submission?.photoPaths != loaded.photoPaths
                submission = loaded
                if changed {
                    deselectedIndices.removeAll()
                    photoUrls = []
                }
                if veteranName.isEmpty { veteranName = loaded.veteranId }
                rebuild()
                if changed || photoUrls.count != loaded.photoPaths.count {
                    photoTask?.cancel()
                    photoTask = Task { [weak self] in
                        guard let self else { return }
                        let name = try? await moderationRepository.veteranName(id: loaded.veteranId)
                        guard !Task.isCancelled else { return }
                        veteranName = name ?? loaded.veteranId
                        await reloadPhotos()
                    }
                }
            }
        } catch {
            if !Task.isCancelled { submissionReviewUiState = .error }
        }
    }

    private func reloadPhotos() async {
        guard let paths = submission?.photoPaths else { return }
        do {
            let urls = try await moderationRepository.resolvePhotoUrls(paths)
            guard !Task.isCancelled, submission?.photoPaths == paths else { return }
            photoUrls = urls
            rebuild()
        } catch {
            if !Task.isCancelled { failure = .network; rebuild() }
        }
    }

    private var selectedPhotos: [String] {
        return photoUrls.enumerated().compactMap { index, url in
            return url.isEmpty || deselectedIndices.contains(index) ? nil : url
        }
    }

    func onAction(_ action: SubmissionReviewUserAction) {
        switch action {
        case .textChanged(let text):
            editedText = text
        case .replyChanged(let text):
            reply = text
        case .retryPhotos:
            Task { await reloadPhotos() }
        case .photoToggled(let index):
            if deselectedIndices.contains(index) {
                deselectedIndices.remove(index)
            } else {
                deselectedIndices.insert(index)
            }
        case .approve:
            approve()
            return
        case .reject:
            reject()
            return
        case .analyze:
            analyze()
            return
        case .applySuggestedText:
            editedText = analysis?.suggestedText ?? editedText
        case .applySuggestedReply:
            reply = analysis?.suggestedReply ?? reply
        }
        rebuild()
    }

    private func approve() {
        guard let submission else {
            return
        }
        guard photoUrls.count == submission.photoPaths.count, !(editedText ?? submission.text).isBlank || !selectedPhotos.isEmpty else { return }
        let approval = SubmissionApproval(
            submission: submission,
            editedText: editedText ?? submission.text,
            approvedPhotoUrls: selectedPhotos,
            photoCaption: String(localized: "from_family_archive", bundle: Bundle.main.path(forResource: "ru", ofType: "lproj").flatMap { return Bundle(path: $0) } ?? .main),
            reply: reply ?? submission.reply
        )
        runDecision { [moderationRepository] in
            try await moderationRepository.approve(approval)
        }
    }

    private func reject() {
        let text = reply ?? submission?.reply ?? ""
        runDecision { [moderationRepository, submissionId] in
            try await moderationRepository.reject(submissionId: submissionId, reply: text)
        }
    }

    private func analyze() {
        guard let submission, !isAnalyzing else {
            return
        }
        isAnalyzing = true
        analysisFailed = false
        rebuild()
        let text = editedText ?? submission.text
        Task {
            do {
                let veteran = try await veteransRepository.originalVeterans().first { return $0.id == submission.veteranId }
                analysis = try await analysisRepository.analyze(analysisInput(veteran: veteran ?? Veteran(), text: text))
            } catch {
                analysisFailed = true
            }
            isAnalyzing = false
            rebuild()
        }
    }

    private func analysisInput(veteran: Veteran, text: String) -> SubmissionAnalysisInput {
        return SubmissionAnalysisInput(
            veteranName: veteran.name.isBlank ? veteranName : veteran.name,
            years: veteran.years,
            birthDate: veteran.birthDate,
            deathDate: veteran.deathDate,
            biography: veteran.allInfo.isBlank ? veteran.baseInfo : veteran.allInfo,
            rewards: RewardsParser.parse(veteran.rewards).map { return L10n.string($0.reward.nameResource) },
            cardMaterials: veteran.veteransInfo.filter { return !VeteranInfoFormat.isMedia($0) },
            submissionText: text,
            photoUrls: selectedPhotos
        )
    }

    private func runDecision(_ decision: @escaping () async throws -> Void) {
        guard !isProcessing else {
            return
        }
        isProcessing = true
        failure = nil
        rebuild()
        Task {
            do {
                guard moderationRepository.reviewerUid == reviewerUid else { throw ModerationError.permissionDenied }
                try await decision()
                isFinished = true
            } catch ModerationError.alreadyReviewed {
                failure = .closed
            } catch ModerationError.permissionDenied {
                failure = .noPermission
            } catch {
                failure = .network
            }
            isProcessing = false
            rebuild()
        }
    }

    private func rebuild() {
        guard let submission else {
            return
        }
        submissionReviewUiState = .success(data: SubmissionReviewUiData(
            veteranName: veteranName,
            contact: submission.contact,
            date: DisplayDate.text(fromMilliseconds: submission.createdAt),
            text: editedText ?? submission.text,
            reply: reply ?? submission.reply,
            photos: photoUrls.enumerated().map { index, url in return ReviewPhotoUi(id: index, url: url, isSelected: !url.isEmpty && !deselectedIndices.contains(index)) },
            status: submission.status,
            isProcessing: isProcessing,
            loadingPhotos: photoUrls.count != submission.photoPaths.count,
            failure: failure,
            isFinished: isFinished,
            analysis: analysis,
            isAnalyzing: isAnalyzing,
            analysisFailed: analysisFailed
        ))
    }
}
