import Foundation

@Observable
final class VeteranEditorViewModel {
    @ObservationIgnored private let media = DraftMediaStore()
    private static let mediaFolder = "veterans"

    private(set) var veteranEditorUiState = VeteranEditorUiState.loading

    @ObservationIgnored private let editorial: VeteranEditorialDataSource
    @ObservationIgnored private var veterans: [Veteran] = []
    @ObservationIgnored private var idAllocation: (token: UUID, task: Task<String, Error>)?
    @ObservationIgnored private let veteranId: String
    @ObservationIgnored private let veteransRepository: VeteransRepository
    @ObservationIgnored private let burialsRepository: BurialsRepository
    let edits: EditSession?
    @ObservationIgnored private let contentEditorRepository: ContentEditorRepository
    @ObservationIgnored private let mediaRepository: MediaRepository
    @ObservationIgnored private let currentUid: String
    @ObservationIgnored private var form: VeteranForm?
    @ObservationIgnored private var burials: [BurialUi] = []
    @ObservationIgnored private var status = EditorStatus()

    init(
        veteranId: String,
        editorial: VeteranEditorialDataSource,
        veteransRepository: VeteransRepository,
        burialsRepository: BurialsRepository,
        contentEditorRepository: ContentEditorRepository,
        mediaRepository: MediaRepository,
        currentUid: String
    ) {
        self.veteranId = veteranId
        self.editorial = editorial
        self.veteransRepository = veteransRepository
        self.burialsRepository = burialsRepository
        self.contentEditorRepository = contentEditorRepository
        self.edits = contentEditorRepository.editSession()
        self.mediaRepository = mediaRepository
        self.currentUid = currentUid
    }

    private var isNew: Bool {
        return veteranId.isEmpty
    }

    func load() async {
        guard form == nil else {
            return
        }
        do {
            let loadedBurials = (try? await burialsRepository.allBurials()) ?? []
            veterans = try await veteransRepository.originalVeterans()
            if isNew {
                guard form == nil else { return }
                form = VeteranForm(id: "")
            } else {
                guard form == nil else { return }
                let id = try await editorial.canonicalId(veteranId)
                if id != veteranId, !veterans.contains(where: { return $0.id == id }) {
                    veteransRepository.invalidate()
                    veterans = try await veteransRepository.originalVeterans()
                }
                if let edits {
                    let (veteran, metadata) = try await edits.open("Veterans/veteran" + id, type: Veteran.self, veteranId: id)
                    var draft = VeteranForm(veteran: veteran)
                    draft.editorial = metadata ?? VeteranEditorial()
                    try edits.baseline(draft.toVeteran(), metadata: metadata)
                    form = draft
                } else {
                    guard let veteran = veterans.first(where: { return $0.id == id }) else {
                        veteranEditorUiState = .error
                        return
                    }
                    let metadata = try await editorial.load(veteran.id)
                    form = VeteranForm(veteran: veteran)
                    form?.editorial = metadata
                }
            }
            burials = loadedBurials.map { return $0.toUiModel() }
            rebuild()
        } catch {
            if form == nil {
                veteranEditorUiState = .error
            }
        }
    }

    func onAction(_ action: VeteranEditorUserAction) {
        guard !status.isSaving else { return }
        switch action {
        case .commentChanged(let value):
            update { $0.editorial.comment = value }
        case .linkChanged(let link):
            update { form in
                form.editorial.changeLink(language: (form.language.contentKey ?? "ru"), link: link)
            }
        case .languageChanged(let value):
            update { $0.language = value }
        case .nameChanged(let value):
            update { $0.text.name = value }
        case .yearsChanged(let value):
            update { $0.years = value }
        case .categoryChanged(let value):
            update { $0.category = value.rawValue }
        case .baseInfoChanged(let value):
            update { form in
                let language = (form.language.contentKey ?? "ru")
                let before = form.text.baseInfo
                form.editorial.moveLinks(language: language, field: "baseInfo", from: before, to: value)
                form.text.baseInfo = value
            }
        case .allInfoChanged(let value):
            update { form in
                let language = (form.language.contentKey ?? "ru")
                let before = form.text.allInfo
                form.editorial.moveLinks(language: language, field: "allInfo", from: before, to: value)
                form.text.allInfo = value
            }
        case .rewardCountChanged(let reward, let delta):
            update { form in
                let count = max((form.rewards[reward] ?? 0) + delta, 0)
                form.rewards[reward] = count == 0 ? nil : count
            }
        case .birthDateChanged(let value):
            update { $0.birthDate = value }
        case .deathDateChanged(let value):
            update { $0.deathDate = value }
        case .burialChanged(let value):
            update { $0.burialId = value }
        case .portraitPicked(let data):
            stagePhoto(data) { $0.portrait = $1 }
        case .audioPicked(let url):
            upload({ try await $0.uploadAudio(fileURL: url, folder: $1) }, copy: url) { $0.audioUrl = $1 }
        case .audioRemoved:
            update { $0.audioUrl = "" }
        case .paragraphAdded:
            update { $0.text.entries.append(InfoEntry(id: UUID(), kind: .paragraph(text: ""))) }
        case .paragraphsCopiedFromOriginal:
            update { form in
                form.text.entries = form.entries.map { return InfoEntry(id: UUID(), kind: $0.kind) }
            }
        case .mediaPicked(let data):
            let language = form?.language ?? .russian
            stagePhoto(data) { form, url in
                var text = form.text(in: language)
                text.entries.append(InfoEntry(id: UUID(), kind: .media(url: url, caption: "")))
                form.setText(text, in: language)
            }
        case .entryChanged(let entry):
            update { form in
                if let index = form.text.entries.firstIndex(where: { return $0.id == entry.id }) {
                    if case .paragraph(let before) = form.text.entries[index].kind, case .paragraph(let next) = entry.kind {
                        form.editorial.moveLinks(language: (form.language.contentKey ?? "ru"), field: "paragraph", from: before, to: next)
                    }
                    form.text.entries[index] = entry
                }
            }
        case .entryMoved(let id, let offset):
            update { form in
                if let index = form.text.entries.firstIndex(where: { return $0.id == id }) {
                    form.text.entries = form.text.entries.moved(index: index, offset: offset)
                }
            }
        case .entryRemoved(let id):
            update { $0.text.entries.removeAll { return $0.id == id } }
        case .failureDismissed:
            status.failure = nil
            rebuild()
        case .save:
            guard let form, form.isValid else {
                return
            }
            runWrite {
                var draft = form
                try self.edits?.verifyOwner()
                draft.id = try await self.ensureId()
                draft = try await self.resolveMedia(draft)
                let veteran = draft.toVeteran()
                let metadata = draft.editorial.matching(veteran)
                if let edits = self.edits {
                    try await edits.save("Veterans/veteran" + veteran.id, veteran, veteranId: veteran.id, metadata: metadata)
                    self.veteransRepository.invalidate()
                } else {
                    try await self.contentEditorRepository.saveVeteran(veteran, editorial: metadata)
                }
            }
        case .delete:
            guard !isNew, let id = form?.id else {
                return
            }
            runWrite {
                if let edits = self.edits {
                    try await edits.delete("Veterans/veteran" + id, veteranId: id)
                    self.veteransRepository.invalidate()
                } else {
                    try await self.contentEditorRepository.deleteVeteran(veteranId: id)
                }
            }
        }
    }

    private func update(_ transform: (inout VeteranForm) -> Void) {
        guard var current = form else {
            return
        }
        transform(&current)
        var tokens: Set<String> = [current.portrait, current.audioUrl]
        for entry in current.entries + current.translations.values.flatMap({ return $0.entries }) {
            if case .media(let url, _) = entry.kind { tokens.insert(url) }
        }
        media.retain(tokens)
        form = current
        rebuild()
    }

    private func stagePhoto(_ data: Data, apply: (inout VeteranForm, String) -> Void) {
        do {
            let token = try media.photo(data)
            update { apply(&$0, token) }
        } catch {
            status.failure = EditorFailure(uploadError: error)
            rebuild()
        }
    }

    private func upload(
        _ request: @escaping (MediaRepository, String) async throws -> String,
        copy: URL? = nil,
        apply: @escaping (inout VeteranForm, String) -> Void
    ) {
        let token = media.add(request, copy: copy)
        update { apply(&$0, token) }
    }

    private func resolveMedia(_ input: VeteranForm) async throws -> VeteranForm {
        var draft = input
        let folder = Self.mediaFolder + "/" + draft.id
        draft.portrait = try await media.resolve(draft.portrait, using: mediaRepository, folder: folder)
        draft.audioUrl = try await media.resolve(draft.audioUrl, using: mediaRepository, folder: folder)
        var additions: [String] = []
        for language in [AppLanguage.russian] + Array(draft.translations.keys) {
            var text = draft.text(in: language)
            var existing = Set<String>()
            for index in text.entries.indices {
                guard case .media(let token, let caption) = text.entries[index].kind else { continue }
                let url = try await media.resolve(token, using: mediaRepository, folder: folder)
                if language == .russian, token != url { additions.append(url) }
                text.entries[index].kind = .media(url: url, caption: caption)
                existing.insert(url)
            }
            if language != .russian, !text.isEmpty {
                for url in additions where existing.insert(url).inserted {
                    text.entries.append(InfoEntry(id: UUID(), kind: .media(url: url, caption: "")))
                }
            }
            draft.setText(text, in: language)
        }
        return draft
    }

    private func ensureId() async throws -> String {
        if let id = form?.id, !id.isEmpty { return id }
        let allocation = idAllocation ?? (token: UUID(), task: Task { try await contentEditorRepository.newVeteranId() })
        idAllocation = allocation
        do {
            let id = try await allocation.task.value
            update { $0.id = id }
            return id
        } catch {
            if idAllocation?.token == allocation.token { idAllocation = nil }
            throw error
        }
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
        veteranEditorUiState = .editing(data: VeteranEditorUiData(veterans: veterans, form: form, burials: burials, isNew: isNew, status: status, currentUid: currentUid))
    }
}
