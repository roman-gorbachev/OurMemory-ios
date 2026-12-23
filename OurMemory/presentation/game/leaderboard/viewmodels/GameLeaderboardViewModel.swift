import Combine
import Foundation

@Observable
final class GameLeaderboardViewModel {
    private static let maxNicknameLength = 24

    @ObservationIgnored private let leaderboardRepository: GameLeaderboardRepository
    @ObservationIgnored private let progressRepository: GameProgressRepository
    @ObservationIgnored private let accountRepository: VisitorAccountRepository
    @ObservationIgnored private let contentCheckRepository: ContentCheckRepository
    @ObservationIgnored private var cancellables = Set<AnyCancellable>()
    @ObservationIgnored private var accountEmail = ""

    private(set) var entries: [LeaderboardEntry] = []
    private(set) var currentUid: String?
    private(set) var currentScore = 0
    private(set) var currentLevel = 1
    var nicknameInput = ""
    private(set) var nicknameError: LeaderboardNicknameError?
    private(set) var isBanned = false
    private(set) var isPublishing = false
    private(set) var publishSuccess = false
    private(set) var publishFailed = false
    var reportingEntry: LeaderboardEntry?
    private(set) var reportSent = false
    private(set) var loading = true

    init(
        leaderboardRepository: GameLeaderboardRepository,
        progressRepository: GameProgressRepository,
        accountRepository: VisitorAccountRepository,
        contentCheckRepository: ContentCheckRepository
    ) {
        self.leaderboardRepository = leaderboardRepository
        self.progressRepository = progressRepository
        self.accountRepository = accountRepository
        self.contentCheckRepository = contentCheckRepository
        bindStreams()
    }

    func onNicknameChanged(_ value: String) {
        nicknameInput = String(value.prefix(Self.maxNicknameLength))
        nicknameError = nil
        publishSuccess = false
        publishFailed = false
    }

    func publishCurrentScore() {
        guard let uid = currentUid, !isBanned, !isPublishing else {
            return
        }
        if let error = LeaderboardNicknameValidator.validate(
            nicknameInput,
            containsOffensiveText: contentCheckRepository.containsOffensiveText
        ) {
            nicknameError = error
            return
        }
        isPublishing = true
        publishSuccess = false
        publishFailed = false
        let name = nicknameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let score = currentScore
        let level = currentLevel
        Task {
            do {
                try await leaderboardRepository.publishScore(uid: uid, displayName: name, score: score, level: level)
                isPublishing = false
                publishSuccess = true
            } catch {
                isPublishing = false
                publishFailed = true
            }
        }
    }

    func requestReport(_ entry: LeaderboardEntry) {
        reportSent = false
        reportingEntry = entry
    }

    func confirmReport() {
        guard let target = reportingEntry else {
            return
        }
        reportingEntry = nil
        let contact = accountEmail
        Task {
            do {
                try await leaderboardRepository.reportNickname(
                    targetUid: target.uid,
                    displayName: target.displayName,
                    reporterContact: contact
                )
                reportSent = true
            } catch {
                reportSent = false
            }
        }
    }

    private func bindStreams() {
        leaderboardRepository.topEntriesPublisher()
            .replaceError(with: [])
            .sink { [weak self] items in
                guard let self else {
                    return
                }
                self.entries = items
                self.loading = false
                if self.nicknameInput.isEmpty, let uid = self.currentUid,
                   let existing = items.first(where: { return $0.uid == uid })?.displayName {
                    self.nicknameInput = existing
                }
            }
            .store(in: &cancellables)

        progressRepository.progressPublisher()
            .sink { [weak self] progress in
                guard let self else {
                    return
                }
                self.currentScore = progress.totalScore
                self.currentLevel = GameRankCalculator.level(for: progress.totalScore)
            }
            .store(in: &cancellables)

        accountRepository.accountPublisher()
            .sink { [weak self] account in
                guard let self else {
                    return
                }
                self.accountEmail = account?.email ?? ""
                self.currentUid = account?.uid
                if self.nicknameInput.isEmpty, let name = account?.name, !name.isEmpty {
                    self.nicknameInput = String(name.prefix(Self.maxNicknameLength))
                }
                if let uid = account?.uid {
                    Task {
                        self.isBanned = (try? await self.leaderboardRepository.isUserBanned(uid: uid)) ?? false
                    }
                } else {
                    self.isBanned = false
                }
            }
            .store(in: &cancellables)
    }
}
