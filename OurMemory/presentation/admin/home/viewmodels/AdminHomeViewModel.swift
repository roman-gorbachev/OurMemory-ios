import Combine
import Foundation

@Observable
final class AdminHomeViewModel {
    private(set) var adminHomeUiData = AdminHomeUiData()

    @ObservationIgnored private let authRepository: AuthRepository
    @ObservationIgnored private let counts: ContentCountsRepository
    @ObservationIgnored private var cancellables = Set<AnyCancellable>()

    init(authRepository: AuthRepository, counts: ContentCountsRepository) {
        self.authRepository = authRepository
        self.counts = counts
        observeAdminHomeUiState()
    }

    func loadContentCounts() async {
        adminHomeUiData.veteransCount = try? await counts.count(DatabaseNodes.veterans)
        adminHomeUiData.burialsCount = try? await counts.count(DatabaseNodes.burials)
        adminHomeUiData.toursCount = try? await counts.count(DatabaseNodes.tours)
    }

    var exitFailed = false

    func signOut() -> Bool {
        do {
            try authRepository.signOut()
            return true
        } catch {
            exitFailed = true
            return false
        }
    }

    private func observeAdminHomeUiState() {
        authRepository.sessionPublisher()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] session in
                self?.adminHomeUiData.email = session.email
                self?.adminHomeUiData.isSuperAdmin = session.isSuperAdmin
            }
            .store(in: &cancellables)
        counts.queue(DatabaseNodes.submissions, status: SubmissionStatusValues.pending)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.adminHomeUiData.pendingSubmissionsCount = $0 }
            .store(in: &cancellables)
        counts.queue(DatabaseNodes.feedback, status: FeedbackStatusValues.new)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.adminHomeUiData.newFeedbackCount = $0 }
            .store(in: &cancellables)
    }
}
