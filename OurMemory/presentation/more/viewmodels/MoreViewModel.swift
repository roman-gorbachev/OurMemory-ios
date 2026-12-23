import Combine
import Foundation

@Observable
final class MoreViewModel {
    private(set) var moreUiData = MoreUiData()

    @ObservationIgnored private let veteransRepository: VeteransRepository
    @ObservationIgnored private let settingsRepository: SettingsRepository
    @ObservationIgnored private let reminderScheduler: ReminderScheduler
    @ObservationIgnored private let visitorAccountRepository: VisitorAccountRepository
    @ObservationIgnored private let signInStatus = CurrentValueSubject<SignInStatus, Never>(.idle)
    @ObservationIgnored private let deletionStatus = CurrentValueSubject<AccountDeletionStatus, Never>(.idle)
    @ObservationIgnored private var cancellables = Set<AnyCancellable>()

    init(
        veteransRepository: VeteransRepository,
        settingsRepository: SettingsRepository,
        reminderScheduler: ReminderScheduler,
        visitorAccountRepository: VisitorAccountRepository,
        myRequestsRepository: MyRequestsRepository
    ) {
        self.veteransRepository = veteransRepository
        self.settingsRepository = settingsRepository
        self.reminderScheduler = reminderScheduler
        self.visitorAccountRepository = visitorAccountRepository
        observeMoreUiState(myRequestsRepository: myRequestsRepository)
    }

    var confirmLogin = false
    var exitFailed = false
    var importFailed = false
    var options = Set<String>()
    private(set) var names: [String: String] = [:]
    private var importUid: String?

    func prepareImport() {
        importUid = moreUiData.account?.uid
        options = visitorAccountRepository.importOptions()
    }

    func loadNames() async {
        guard !options.isEmpty else { return }
        let veterans = (try? await veteransRepository.allVeterans()) ?? []
        names = Dictionary(veterans.map { return ($0.id, $0.name) }) { first, _ in return first }
    }

    func importSelected(_ ids: Set<String>) async {
        guard let importUid else { return }
        do { try await visitorAccountRepository.importFavorites(ids, uid: importUid) }
        catch { importFailed = true }
    }

    func confirm(_ accept: Bool) async {
        let success = await visitorAccountRepository.confirmSwitch(accept)
        signInStatus.send(success || !accept ? .idle : .failed)
    }

    func onAction(_ action: MoreUserAction) {
        switch action {
        case .themeModeChanged(let mode):
            settingsRepository.setThemeMode(mode)
        case .textScaleChanged(let scale):
            settingsRepository.setTextScale(scale)
        case .languageChanged(let language):
            settingsRepository.setLanguage(language)
        case .victoryDayReminderChanged(let isEnabled):
            settingsRepository.setVictoryDayReminder(isEnabled: isEnabled)
            Task {
                if isEnabled {
                    _ = await ReminderNotifications.requestAuthorization()
                }
                await reminderScheduler.setVictoryDayReminder(isEnabled: isEnabled)
            }
        case .favoriteRemindersChanged(let isEnabled):
            settingsRepository.setFavoriteReminders(isEnabled: isEnabled)
            if isEnabled {
                Task { _ = await ReminderNotifications.requestAuthorization() }
            }
        case .googleSignInStarted:
            signInStatus.send(.inProgress)
        case .googleTokensReceived(let idToken, let accessToken):
            Task {
                let result = await visitorAccountRepository.signInWithGoogle(idToken: idToken, accessToken: accessToken)
                if result == .confirmationRequired { confirmLogin = true; return }
                signInStatus.send(result == .success ? .idle : .failed)
            }
        case .googleSignInFailed(let status):
            signInStatus.send(status)
        case .signOut:
            signInStatus.send(.idle)
            deletionStatus.send(.idle)
            do { try visitorAccountRepository.signOut() } catch { exitFailed = true }
        case .deleteAccountStarted:
            deletionStatus.send(.inProgress)
        case .deleteAccountTokensReceived(let idToken, let accessToken):
            Task {
                let result = await visitorAccountRepository.deleteAccount(idToken: idToken, accessToken: accessToken)
                deletionStatus.send(result == .success ? .idle : .failed)
            }
        case .deleteAccountFailed(let status):
            deletionStatus.send(status)
        }
    }

    private func observeMoreUiState(myRequestsRepository: MyRequestsRepository) {
        let base = settingsRepository.settingsPublisher()
            .combineLatest(myRequestsRepository.unseenCountPublisher(), visitorAccountRepository.accountPublisher(), signInStatus)
        base.combineLatest(deletionStatus)
            .map { tuple, deleteState in
                return MoreUiData(
                    settings: tuple.0,
                    unseenRequestsCount: tuple.1,
                    account: tuple.2,
                    signInStatus: tuple.3,
                    deletionStatus: deleteState
                )
            }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.moreUiData = $0 }
            .store(in: &cancellables)
    }
}
