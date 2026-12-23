import Combine
import Foundation

@Observable
final class MemoryRouteViewModel {
    @ObservationIgnored private let routeQuestsRepository: RouteQuestsRepository
    @ObservationIgnored private let progressRepository: GameProgressRepository
    @ObservationIgnored private var progressCancellable: AnyCancellable?

    private(set) var routes: [QuestRoute] = []
    private(set) var selectedRouteIndex = 0
    private(set) var selectedStopIndex = 0
    private(set) var stopScores: [String: Int] = [:]
    private(set) var activeCheckpoint: QuestStop?
    private(set) var checkpointMode: QuestCheckMode?
    private(set) var wrongOptionIndex: Int?
    var showQrScanner = false
    private(set) var qrMismatch = false

    init(
        routeQuestsRepository: RouteQuestsRepository,
        progressRepository: GameProgressRepository
    ) {
        self.routeQuestsRepository = routeQuestsRepository
        self.progressRepository = progressRepository
        self.routes = routeQuestsRepository.loadRoutes()
        self.stopScores = progressRepository.currentProgress().routeStopScores
        self.progressCancellable = progressRepository.progressPublisher().sink { [weak self] progress in
            self?.stopScores = progress.routeStopScores
        }
    }

    var currentRoute: QuestRoute? {
        guard routes.indices.contains(selectedRouteIndex) else {
            return nil
        }
        return routes[selectedRouteIndex]
    }

    var currentStop: QuestStop? {
        guard let route = currentRoute, route.stops.indices.contains(selectedStopIndex) else {
            return nil
        }
        return route.stops[selectedStopIndex]
    }

    func selectRoute(_ index: Int) {
        guard routes.indices.contains(index) else {
            return
        }
        selectedRouteIndex = index
        selectedStopIndex = 0
        qrMismatch = false
    }

    func selectStop(_ index: Int) {
        guard let route = currentRoute, route.stops.indices.contains(index) else {
            return
        }
        selectedStopIndex = index
        qrMismatch = false
    }

    func openQrScanner() {
        qrMismatch = false
        showQrScanner = true
    }

    func onQrScanned(_ rawValue: String) {
        guard let stop = currentStop else {
            return
        }
        showQrScanner = false
        if VeteranLink.parseVeteranId(rawValue) == stop.veteranId {
            qrMismatch = false
            activeCheckpoint = stop
            checkpointMode = .qr
            wrongOptionIndex = nil
        } else {
            qrMismatch = true
        }
    }

    func openRemoteCheckpoint() {
        guard let stop = currentStop else {
            return
        }
        qrMismatch = false
        activeCheckpoint = stop
        checkpointMode = .remote
        wrongOptionIndex = nil
    }

    func dismissCheckpoint() {
        activeCheckpoint = nil
        checkpointMode = nil
        wrongOptionIndex = nil
    }

    func answerCheckpoint(_ optionIndex: Int) {
        guard let stop = activeCheckpoint, let mode = checkpointMode else {
            return
        }
        if optionIndex != stop.correctIndex {
            wrongOptionIndex = optionIndex
            return
        }
        activeCheckpoint = nil
        checkpointMode = nil
        wrongOptionIndex = nil
        let merged = progressRepository.mergeAndSave(
            GameProgress(routeStopScores: [stop.id: mode.points])
        )
        stopScores = merged.routeStopScores
        if let route = currentRoute,
           let nextIndex = route.stops.firstIndex(where: { return (stopScores[$0.id] ?? 0) == 0 }) {
            selectedStopIndex = nextIndex
        }
    }
}
