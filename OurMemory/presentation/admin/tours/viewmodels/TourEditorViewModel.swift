import Foundation

@Observable
final class TourEditorViewModel {
    @ObservationIgnored private let media = DraftMediaStore()
    private static let mediaFolder = "tours"
    private static let namesSeparator = ", "

    private(set) var tourEditorUiState = TourEditorUiState.loading

    @ObservationIgnored private let tourId: String
    @ObservationIgnored private let toursRepository: ToursRepository
    @ObservationIgnored private let burialsRepository: BurialsRepository
    @ObservationIgnored private let veteransRepository: VeteransRepository
    private var originalStops: [UUID] = []
    let edits: EditSession?
    @ObservationIgnored private let contentEditorRepository: ContentEditorRepository
    @ObservationIgnored private let mediaRepository: MediaRepository
    @ObservationIgnored private let currentUid: String
    @ObservationIgnored private var form: TourForm?
    @ObservationIgnored private var burials: [AdminBurialItemUi] = []
    @ObservationIgnored private var status = EditorStatus()

    init(
        tourId: String,
        toursRepository: ToursRepository,
        burialsRepository: BurialsRepository,
        veteransRepository: VeteransRepository,
        contentEditorRepository: ContentEditorRepository,
        mediaRepository: MediaRepository,
        currentUid: String
    ) {
        self.tourId = tourId
        self.toursRepository = toursRepository
        self.burialsRepository = burialsRepository
        self.veteransRepository = veteransRepository
        self.contentEditorRepository = contentEditorRepository
        self.edits = contentEditorRepository.editSession()
        self.mediaRepository = mediaRepository
        self.currentUid = currentUid
    }

    private var isNew: Bool {
        return tourId.isEmpty
    }

    func load() async {
        guard form == nil else {
            return
        }
        do {
            let veterans = (try? await veteransRepository.allVeterans()) ?? []
            let namesByBurial = Dictionary(grouping: veterans.filter { return !$0.burialId.isBlank }) { return $0.burialId }
            burials = try await burialsRepository.allBurials().map { burial in
                return AdminBurialItemUi(
                    burial: burial.toUiModel(),
                    type: BurialType(value: burial.type),
                    veteranNames: (namesByBurial[burial.id] ?? []).map(\.name).joined(separator: Self.namesSeparator)
                )
            }
            if isNew {
                form = TourForm(id: contentEditorRepository.newTourId())
            } else if let edits {
                let (tour, _) = try await edits.open("Tours/" + tourId, type: Tour.self)
                let draft = TourForm(tour: tour)
                try edits.baseline(draft.toTour())
                originalStops = draft.stops.map { return $0.id }
                form = draft
            } else if let tour = try await toursRepository.originalTours().first(where: { return $0.id == tourId }) {
                form = TourForm(tour: tour)
            } else {
                tourEditorUiState = .error
                return
            }
            rebuild()
        } catch {
            tourEditorUiState = .error
        }
    }

    func onAction(_ action: TourEditorUserAction) {
        guard !status.isSaving else { return }
        switch action {
        case .languageChanged(let value):
            update { $0.language = value }
        case .titleChanged(let value):
            update { $0.text.title = value }
        case .descriptionChanged(let value):
            update { $0.text.description = value }
        case .stopAdded(let burialId):
            update { $0.stops.append(TourStopForm(burialId: burialId)) }
        case .stopTextChanged(let id, let text):
            updateStopContent(id) { $0.text = text }
        case .stopAudioPicked(let id, let url):
            uploadAudio(for: id, fileURL: url)
        case .stopAudioRemoved(let id):
            updateStopContent(id) { $0.audioUrl = "" }
        case .stopsMoved(let offsets, let destination):
            update { $0.stops.move(fromOffsets: offsets, toOffset: destination) }
        case .stopsRemoved(let offsets):
            update { $0.stops.remove(atOffsets: offsets) }
        case .failureDismissed:
            status.failure = nil
            rebuild()
        case .save:
            guard let form, form.isValid else {
                return
            }
            runWrite {
                try self.edits?.verifyOwner()
                var form = form
                let folder = Self.mediaFolder + "/" + form.id
                for index in form.stops.indices {
                    var stop = form.stops[index]
                    for language in [AppLanguage.russian] + Array(stop.translations.keys) {
                        var value = stop.content(in: language)
                        value.audioUrl = try await self.media.resolve(value.audioUrl, using: self.mediaRepository, folder: folder)
                        stop.setContent(value, in: language)
                    }
                    form.stops[index] = stop
                }
                if let edits = self.edits {
                    let indices = form.stops.map { return self.originalStops.firstIndex(of: $0.id) }
                    try await edits.save("Tours/" + form.id, form.toTour(), stopIndices: indices)
                    self.toursRepository.invalidate()
                } else {
                    try await self.contentEditorRepository.saveTour(form.toTour())
                }
            }
        case .delete:
            guard !isNew else {
                return
            }
            runWrite {
                if let edits = self.edits {
                    try await edits.delete("Tours/" + self.tourId)
                    self.toursRepository.invalidate()
                } else {
                    try await self.contentEditorRepository.deleteTour(tourId: self.tourId)
                }
            }
        }
    }

    private func update(_ transform: (inout TourForm) -> Void) {
        guard var current = form else {
            return
        }
        transform(&current)
        let audio = current.stops.flatMap { stop in
            return [stop.audioUrl] + stop.translations.values.map(\.audioUrl)
        }
        media.retain(Set(audio))
        form = current
        rebuild()
    }

    private func updateStop(_ id: UUID, _ transform: (inout TourStopForm) -> Void) {
        update { form in
            if let index = form.stops.firstIndex(where: { return $0.id == id }) {
                transform(&form.stops[index])
            }
        }
    }

    private func updateStopContent(_ id: UUID, in language: AppLanguage? = nil, _ transform: (inout TourStopTranslation) -> Void) {
        let language = language ?? form?.language ?? .russian
        updateStop(id) { stop in
            var content = stop.content(in: language)
            transform(&content)
            stop.setContent(content, in: language)
        }
    }

    private func uploadAudio(for stopId: UUID, fileURL: URL) {
        guard let form else {
            return
        }
        let token = media.add({ repository, folder in
            return try await repository.uploadAudio(fileURL: fileURL, folder: folder)
        }, copy: fileURL)
        updateStopContent(stopId, in: form.language) { $0.audioUrl = token }
    }

    private func runWrite(_ write: @escaping () async throws -> Void) {
        guard !status.isBusy else {
            return
        }
        status.isSaving = true
        status.failure = nil
        rebuild()
        Task {
            do {
                try await write()
                status.isClosed = true
            } catch let error as MediaError {
                status.failure = EditorFailure(uploadError: error)
            } catch {
                status.failure = .save
            }
            status.isSaving = false
            rebuild()
        }
    }

    private func rebuild() {
        guard let form else {
            return
        }
        tourEditorUiState = .editing(data: TourEditorUiData(form: form, burials: burials, isNew: isNew, status: status, currentUid: currentUid))
    }
}
