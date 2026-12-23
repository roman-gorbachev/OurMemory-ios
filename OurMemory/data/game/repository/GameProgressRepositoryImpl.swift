import Combine
import Foundation

final class GameProgressRepositoryImpl: GameProgressRepository {
    private let localDataSource: GameProgressLocalDataSource
    private let remoteDataSource: GameProgressRemoteDataSource?
    private let accountDataSource: GoogleAccountDataSource?
    private let progressSubject: CurrentValueSubject<GameProgress, Never>
    private var cancellable: AnyCancellable?

    init(
        localDataSource: GameProgressLocalDataSource,
        remoteDataSource: GameProgressRemoteDataSource? = nil,
        accountDataSource: GoogleAccountDataSource? = nil
    ) {
        self.localDataSource = localDataSource
        self.remoteDataSource = remoteDataSource
        self.accountDataSource = accountDataSource
        self.progressSubject = CurrentValueSubject(localDataSource.read())
        bindStreams()
    }

    func progressPublisher() -> AnyPublisher<GameProgress, Never> {
        return progressSubject.removeDuplicates().eraseToAnyPublisher()
    }

    func currentProgress() -> GameProgress {
        return localDataSource.read()
    }

    func mergeAndSave(_ incoming: GameProgress) -> GameProgress {
        let merged = localDataSource.mergeAndSave(incoming)
        progressSubject.send(merged)
        if let uid = accountDataSource?.currentAccount()?.uid, let remoteDataSource {
            Task {
                try? await remoteDataSource.write(uid: uid, progress: merged)
            }
        }
        return merged
    }

    func clearLocal() {
        localDataSource.clear()
        progressSubject.send(GameProgress())
    }

    private func bindStreams() {
        guard let remoteDataSource, let accountDataSource else {
            cancellable = localDataSource.progressPublisher().sink { [weak self] progress in
                self?.progressSubject.send(progress)
            }
            return
        }
        let local = localDataSource
        cancellable = accountDataSource.accountPublisher()
            .map { return $0?.uid }
            .removeDuplicates()
            .map { uid -> AnyPublisher<GameProgress, Never> in
                guard let uid else {
                    return local.progressPublisher()
                }
                return remoteDataSource.progressPublisher(uid: uid)
                    .map { remote -> GameProgress in
                        let storedLocal = local.read()
                        let merged = remote.map { return GameProgressMerger.merge(storedLocal, $0) } ?? storedLocal
                        if merged != storedLocal {
                            _ = local.mergeAndSave(merged)
                        }
                        if merged != remote, merged.totalScore > 0 {
                            Task {
                                try? await remoteDataSource.write(uid: uid, progress: merged)
                            }
                        }
                        return merged
                    }
                    .catch { _ in return local.progressPublisher() }
                    .prepend(local.read())
                    .eraseToAnyPublisher()
            }
            .switchToLatest()
            .sink { [weak self] progress in
                self?.progressSubject.send(progress)
            }
    }
}
