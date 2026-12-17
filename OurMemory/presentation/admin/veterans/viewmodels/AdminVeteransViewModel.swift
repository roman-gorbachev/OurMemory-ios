import Foundation
import Combine

@Observable
final class AdminVeteransViewModel {
    private(set) var adminVeteransUiState = AdminVeteransUiState.loading
    var search = "" {
        didSet {
            rebuild()
        }
    }

    var colorError = false
    @ObservationIgnored private let editorial: VeteranEditorialDataSource
    @ObservationIgnored private var colors: [String: String] = [:]
    @ObservationIgnored private let veteransRepository: VeteransRepository
    @ObservationIgnored private var veterans: [Veteran]?

    init(veteransRepository: VeteransRepository, editorial: VeteranEditorialDataSource) {
        self.veteransRepository = veteransRepository
        self.editorial = editorial
    }

    @ObservationIgnored private var marks: AnyCancellable?

    func load() async {
        do {
            if marks == nil {
                marks = editorial.colors().sink(receiveCompletion: { [weak self] _ in
                    self?.marks = nil
                    self?.colorError = true
                }, receiveValue: { [weak self] values in
                    self?.colors = values
                    self?.rebuild()
                })
            }
            let latest = try await veteransRepository.allVeterans()
            guard !Task.isCancelled else { return }
            veterans = latest
            rebuild()
        } catch {
            adminVeteransUiState = .error
        }
    }

    func setColor(_ id: String, color: String?) async {
        do {
            try await editorial.setColor(id, color: color)
            colors[id] = color
            rebuild()
        } catch {
            colorError = true
        }
    }

    private func rebuild() {
        guard let veterans else {
            return
        }
        let query = search.trimmed
        adminVeteransUiState = .success(data: veterans
            .filter { return query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
            .sorted { return (Int($0.id) ?? Int.max) < (Int($1.id) ?? Int.max) }
            .map { return AdminVeteranItemUi(id: $0.id, name: $0.name, years: $0.years, portrait: $0.portrait, color: colors[$0.id]) })
    }
}
