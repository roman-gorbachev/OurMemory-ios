import Foundation

@Observable
final class BurialEditorViewModel {
    @ObservationIgnored private let media = DraftMediaStore()
    private static let mediaFolder = "burials"

    private(set) var burialEditorUiState = BurialEditorUiState.loading

    @ObservationIgnored private let burialId: String
    @ObservationIgnored private let burialsRepository: BurialsRepository
    let edits: EditSession?
    @ObservationIgnored private let contentEditorRepository: ContentEditorRepository
    @ObservationIgnored private let mediaRepository: MediaRepository
    @ObservationIgnored private let currentUid: String
    @ObservationIgnored private var form: BurialForm?
    @ObservationIgnored private var status = EditorStatus()

    init(
        burialId: String,
        burialsRepository: BurialsRepository,
        contentEditorRepository: ContentEditorRepository,
        mediaRepository: MediaRepository,
        currentUid: String
    ) {
        self.burialId = burialId
        self.burialsRepository = burialsRepository
        self.contentEditorRepository = contentEditorRepository
        self.edits = contentEditorRepository.editSession()
        self.mediaRepository = mediaRepository
        self.currentUid = currentUid
    }

    private var isNew: Bool {
        return burialId.isEmpty
    }

    func load() async {
        guard form == nil else {
            return
        }
        if isNew {
            form = BurialForm(
                id: contentEditorRepository.newBurialId(),
                latitude: CemeteryLocation.latitude,
                longitude: CemeteryLocation.longitude
            )
            rebuild()
            return
        }
        if let edits {
            do {
                let (burial, _) = try await edits.open("Burials/" + burialId, type: Burial.self)
                let draft = BurialForm(burial: burial)
                try edits.baseline(draft.toBurial())
                form = draft
                rebuild()
            } catch {
                burialEditorUiState = .error
            }
            return
        }
        guard let burial = try? await burialsRepository.originalBurials().first(where: { return $0.id == burialId }) else {
            burialEditorUiState = .error
            return
        }
        form = BurialForm(burial: burial)
        rebuild()
    }

    func onAction(_ action: BurialEditorUserAction) {
        guard !status.isSaving else { return }
        switch action {
        case .languageChanged(let value):
            update { $0.language = value }
        case .typeChanged(let value):
            update { $0.type = value }
        case .sectionChanged(let value):
            update { $0.section = value }
        case .rowChanged(let value):
            update { $0.row = value }
        case .placeChanged(let value):
            update { $0.place = value }
        case .descriptionChanged(let value):
            update { $0.descriptionText = value }
        case .latitudeChanged(let value):
            update { $0.latitude = value }
        case .longitudeChanged(let value):
            update { $0.longitude = value }
        case .pointPicked(let latitude, let longitude):
            update { form in
                form.latitude = Coordinates.text(latitude)
                form.longitude = Coordinates.text(longitude)
            }
        case .photoPicked(let data):
            uploadPhoto(data)
        case .photoRemoved:
            update { $0.photo = "" }
        case .failureDismissed:
            status.failure = nil
            rebuild()
        case .save:
            save()
        }
    }

    private func update(_ transform: (inout BurialForm) -> Void) {
        guard var current = form else {
            return
        }
        transform(&current)
        media.retain([current.photo])
        form = current
        rebuild()
    }

    private func uploadPhoto(_ data: Data) {
        do {
            let token = try media.photo(data)
            update { $0.photo = token }
        } catch {
            status.failure = EditorFailure(uploadError: error)
            rebuild()
        }
    }

    private func save() {
        guard let form, form.isValid, !status.isBusy else {
            return
        }
        status.isSaving = true
        status.failure = nil
        rebuild()
        Task {
            do {
                try edits?.verifyOwner()
                var form = form
                form.photo = try await media.resolve(form.photo, using: mediaRepository, folder: Self.mediaFolder + "/" + form.id)
                if let edits {
                    try await edits.save("Burials/" + form.id, form.toBurial())
                    burialsRepository.invalidate()
                } else {
                    try await contentEditorRepository.saveBurial(form.toBurial())
                }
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
        burialEditorUiState = .editing(data: BurialEditorUiData(form: form, isNew: isNew, status: status, currentUid: currentUid))
    }
}
