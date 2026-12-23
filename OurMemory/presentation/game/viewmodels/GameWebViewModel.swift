import Combine
import Foundation

@Observable
final class GameWebViewModel {
    private static let defaultHeroBatch = 48
    private static let localeBe = "be"
    private static let mediaVeteranPrefix = "/media/veteran/"

    @ObservationIgnored private let progressRepository: GameProgressRepository
    @ObservationIgnored private let veteransRepository: VeteransRepository
    @ObservationIgnored private var progressCancellable: AnyCancellable?
    @ObservationIgnored private var portraitUrlCache: [String: String] = [:]

    private(set) var uiState: GameWebUiState = .loading
    private(set) var canPopNative = false
    private(set) var latestProgress: GameProgress

    init(
        progressRepository: GameProgressRepository,
        veteransRepository: VeteransRepository
    ) {
        self.progressRepository = progressRepository
        self.veteransRepository = veteransRepository
        self.latestProgress = progressRepository.currentProgress()
        self.progressCancellable = progressRepository.progressPublisher().sink { [weak self] updated in
            self?.latestProgress = updated
        }
    }

    func onWebReady(config: GameHostConfig, requestId: String?, sendToWeb: (String) -> Void) {
        let progress = progressRepository.currentProgress()
        latestProgress = progress
        if let json = GameBridgeProtocol.encodeHostInit(config: config, progress: progress, requestId: requestId) {
            sendToWeb(json)
        }
        uiState = .ready
    }

    func onSaveProgress(_ incoming: GameProgress, requestId: String?, sendToWeb: (String) -> Void) {
        let merged = progressRepository.mergeAndSave(incoming)
        latestProgress = merged
        if let json = GameBridgeProtocol.encodeSaveProgressSuccess(progress: merged, requestId: requestId) {
            sendToWeb(json)
        }
    }

    func onRequestHeroes(
        veteranIds: [String],
        requestId: String?,
        sendToWeb: @escaping (String) -> Void
    ) {
        Task {
            let veterans = (try? await veteransRepository.allVeterans()) ?? []
            let requestedSet = Set(veteranIds)
            let selected = requestedSet.isEmpty
                ? Array(veterans.prefix(Self.defaultHeroBatch))
                : veterans.filter { return requestedSet.contains($0.id) }
            var dtos: [GameHeroDto] = []
            for veteran in selected {
                if !veteran.portrait.isEmpty {
                    portraitUrlCache[veteran.id] = veteran.portrait
                }
                dtos.append(Self.mapHeroDto(veteran))
            }
            if let json = GameBridgeProtocol.encodeHeroesData(heroes: dtos, requestId: requestId) {
                sendToWeb(json)
            }
        }
    }

    func resolvePortraitUrl(for veteranId: String) async -> String? {
        var raw = portraitUrlCache[veteranId]
        if raw == nil {
            let veterans = (try? await veteransRepository.allVeterans()) ?? []
            if let found = veterans.first(where: { return $0.id == veteranId }), !found.portrait.isEmpty {
                portraitUrlCache[veteranId] = found.portrait
                raw = found.portrait
            }
        }
        guard let raw, !raw.isEmpty else {
            return nil
        }
        return await veteransRepository.resolveDirectUrl(raw)
    }

    func onRouteChanged(canPopNative: Bool) {
        self.canPopNative = canPopNative
    }

    func onLoadFailed() {
        uiState = .error
    }

    func onRetry() {
        uiState = .loading
    }

    private static func mapHeroDto(_ veteran: Veteran) -> GameHeroDto {
        let rewardIds = veteran.rewards
            .components(separatedBy: CharacterSet(charactersIn: ",; \t\n"))
            .compactMap { return Int($0.trimmingCharacters(in: .whitespaces)) }
        var seen = Set<Int>()
        let uniqueRewards = rewardIds.filter { return seen.insert($0).inserted }
        let beInfo = veteran.translations[localeBe]?.baseInfo
        return GameHeroDto(
            id: veteran.id,
            fullName: veteran.name,
            years: veteran.years,
            category: veteran.category,
            baseInfo: veteran.baseInfo,
            baseInfoBe: (beInfo?.isEmpty == false) ? beInfo : nil,
            rewardIds: uniqueRewards,
            portraitUrl: "\(mediaVeteranPrefix)\(veteran.id)"
        )
    }
}
