import Combine
import Foundation

final class MyRequestsRepositoryImpl: MyRequestsRepository {
    private let source: MyRequestsDataSource
    private let seen: RequestsSeenLocalDataSource
    private let results = CurrentValueSubject<Result<[MyRequest], Error>, Never>(.success([]))
    private let count = CurrentValueSubject<Int, Never>(0)
    private var session: AnyCancellable?
    private var records: AnyCancellable?
    private var owner: String?

    init(dataSource: MyRequestsDataSource, seenDataSource: RequestsSeenLocalDataSource) {
        source = dataSource
        seen = seenDataSource
        session = source.currentUidPublisher().removeDuplicates().sink { [weak self] uid in
            self?.observe(uid)
        }
    }

    private func observe(_ uid: String?) {
        records = nil
        owner = uid
        count.send(0)
        results.send(.success([]))
        guard let uid else { return }
        records = source.submissionsPublisher(authorUid: uid)
            .combineLatest(source.feedbackPublisher(authorUid: uid))
            .retry(1)
            .sink(receiveCompletion: { [weak self] completion in
                if case .failure(let error) = completion, self?.owner == uid {
                    self?.results.send(.failure(error))
                }
            }, receiveValue: { [weak self] submissions, feedback in
                guard let self, owner == uid else { return }
                let requests = (submissions.map { return $0.toMyRequest() } + feedback.map { return $0.toMyRequest() })
                    .filter { return !$0.id.isBlank }
                    .sorted { return $0.createdAt > $1.createdAt }
                count.send(seen.count(uid: uid, requests: requests))
                results.send(.success(requests))
            })
    }

    func myRequestsPublisher() -> AnyPublisher<[MyRequest], Error> {
        if case .failure = results.value { observe(owner) }
        return results.tryMap { return try $0.get() }.eraseToAnyPublisher()
    }

    func unseenCountPublisher() -> AnyPublisher<Int, Never> {
        return count.removeDuplicates().eraseToAnyPublisher()
    }

    func markSeen(_ requests: [MyRequest]) {
        guard let owner, case .success(let latest) = results.value, latest == requests else { return }
        seen.mark(uid: owner, requests: requests)
        count.send(0)
    }
}
