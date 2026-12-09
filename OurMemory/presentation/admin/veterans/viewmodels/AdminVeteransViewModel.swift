import Foundation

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

    func load() async {
        do {
            colors = try await editorial.colors()
            veterans = try await veteransRepository.allVeterans()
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
