import Combine
import Foundation

@Observable
final class MyRequestsViewModel {
    private(set) var myRequestsUiState = MyRequestsUiState.loading

    @ObservationIgnored private let myRequestsRepository: MyRequestsRepository
    @ObservationIgnored private let veteransRepository: VeteransRepository
    @ObservationIgnored private var cancellables = Set<AnyCancellable>()
    @ObservationIgnored private var names: [String: String] = [:]
    @ObservationIgnored private var requests: [MyRequest]?

    init(myRequestsRepository: MyRequestsRepository, veteransRepository: VeteransRepository) {
        self.myRequestsRepository = myRequestsRepository
        self.veteransRepository = veteransRepository
        observeMyRequestsUiState()
    }

    func loadNames() async {
        let veterans = (try? await veteransRepository.allVeterans()) ?? []
        names = Dictionary(veterans.map { return ($0.id, $0.name) }) { first, _ in return first }
        rebuild()
    }

    private var active = false

    func setActive(_ value: Bool) {
        active = value
        if value { retry() }
        if active, let requests { myRequestsRepository.markSeen(requests) }
    }

    func retry() {
        myRequestsRepository.retry()
    }

    private func observeMyRequestsUiState() {
        myRequestsRepository.statePublisher()
            .sink { [weak self] state in
                guard let self else { return }
                requests = nil
                switch state {
                case .loading:
                    myRequestsUiState = .loading
                case .failed:
                    myRequestsUiState = .error
                case .loaded(let items):
                    requests = items
                    rebuild()
                    if active { myRequestsRepository.markSeen(items) }
                }
            }
            .store(in: &cancellables)
    }

    private func rebuild() {
        guard let requests else {
            return
        }
        myRequestsUiState = .success(data: requests.map { request in
            return MyRequestItemUi(
                requestId: request.id,
                kind: request.kind,
                veteranName: names[request.veteranId] ?? "",
                text: request.text,
                status: request.status,
                reply: request.reply,
                date: DisplayDate.text(fromMilliseconds: request.createdAt)
            )
        })
    }
}
