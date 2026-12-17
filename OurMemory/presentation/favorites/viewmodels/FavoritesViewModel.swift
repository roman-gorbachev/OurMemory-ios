import Combine
import Foundation

@Observable
final class FavoritesViewModel {
    private(set) var favoritesUiState = FavoritesUiState.loading

    private(set) var syncFailed = false
    @ObservationIgnored private var loading: Task<Void, Never>?
    @ObservationIgnored private let favoritesRepository: FavoritesRepository
    @ObservationIgnored private let veteransRepository: VeteransRepository
    @ObservationIgnored private var cancellables = Set<AnyCancellable>()

    init(favoritesRepository: FavoritesRepository, veteransRepository: VeteransRepository) {
        self.favoritesRepository = favoritesRepository
        self.veteransRepository = veteransRepository
        observeFavoritesUiState(favoritesRepository: favoritesRepository)
    }

    func retry() { favoritesRepository.reconnect() }

    private func observeFavoritesUiState(favoritesRepository: FavoritesRepository) {
        favoritesRepository.syncErrors()
            .sink { [weak self] in self?.syncFailed = $0 }
            .store(in: &cancellables)
        favoritesRepository.favoritesPublisher()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] favorites in
                self?.loading?.cancel()
                self?.favoritesUiState = .loading
                self?.loading = Task { [weak self] in await self?.rebuild(favorites: favorites) }
            }
            .store(in: &cancellables)
    }

    private func rebuild(favorites: Set<String>) async {
        do {
            let veterans = try await veteransRepository.allVeterans()
            guard !Task.isCancelled else { return }
            favoritesUiState = .success(data: veterans
                .filter { return favorites.contains($0.id) }
                .map { return FavoriteVeteranUi(id: $0.id, name: $0.name, years: $0.years, portrait: $0.portrait) })
        } catch {
            if !Task.isCancelled { favoritesUiState = .error }
        }
    }
}
