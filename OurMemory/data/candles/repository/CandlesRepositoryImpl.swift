import Combine
import Foundation

final class CandlesRepositoryImpl: CandlesRepository {
    private let editorial: VeteranEditorialDataSource?
    private let remoteDataSource: CandlesRemoteDataSource
    private let localDataSource: CandlesLocalDataSource
    private let calendar: Calendar
    private let now: () -> Date
    private var lightingIds = Set<String>()

    init(
        remoteDataSource: CandlesRemoteDataSource,
        localDataSource: CandlesLocalDataSource,
        calendar: Calendar,
        now: @escaping () -> Date,
        editorial: VeteranEditorialDataSource? = nil
    ) {
        self.editorial = editorial
        self.remoteDataSource = remoteDataSource
        self.localDataSource = localDataSource
        self.calendar = calendar
        self.now = now
    }

    func candleStatePublisher(veteranId: String) -> AnyPublisher<CandleState, Error> {
        Task { await migrateLocalDate(veteranId) }
        return remoteDataSource.candlesPublisher(veteranId: veteranId)
            .combineLatest(localDataSource.lastLitDatePublisher(veteranId: veteranId).setFailureType(to: Error.self))
            .map { [weak self] count, lastLitDate in
                return CandleState(count: count, isLitToday: lastLitDate == self?.today())
            }
            .eraseToAnyPublisher()
    }

    func lightCandle(veteranId: String) async throws {
        guard lightingIds.insert(veteranId).inserted else {
            return
        }
        defer { lightingIds.remove(veteranId) }
        await migrateLocalDate(veteranId)
        let today = today()
        guard localDataSource.lastLitDate(veteranId: veteranId) != today else {
            return
        }
        try await remoteDataSource.lightCandle(veteranId: veteranId)
        localDataSource.saveLastLitDate(veteranId: veteranId, date: today)
    }

    private func migrateLocalDate(_ id: String) async {
        guard let aliases = try? await editorial?.aliases() else { return }
        let latest = aliases.compactMap { old, new in return new == id ? localDataSource.lastLitDate(veteranId: old) : nil }.max()
        let current = localDataSource.lastLitDate(veteranId: id)
        if let latest, latest > (current ?? "") { localDataSource.saveLastLitDate(veteranId: id, date: latest) }
    }

    private func today() -> String {
        return IsoDate(date: now(), calendar: calendar).text
    }
}
