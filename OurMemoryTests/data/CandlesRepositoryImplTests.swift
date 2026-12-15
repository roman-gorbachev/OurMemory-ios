import Combine
import XCTest
@testable import OurMemory

final class CandlesRepositoryImplTests: XCTestCase {
    private static let veteranId = "10"

    private let remote = FakeCandlesRemote()
    private let local = FakeCandlesLocal()
    private var now = ISO8601DateFormatter().date(from: "2026-05-09T08:00:00Z") ?? Date()

    private lazy var repository = CandlesRepositoryImpl(
        remoteDataSource: remote,
        localDataSource: local,
        calendar: utcCalendar,
        now: { [unowned self] in return self.now }
    )

    private var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return calendar
    }

    func testTapIsBlockedBeforeTaskStartsAndDuringCounterAnimation() {
        var state = CandleState()
        XCTAssertTrue(state.beginLighting())
        XCTAssertFalse(state.beginLighting())
        state.receive(CandleState(count: 1, isLitToday: false))
        XCTAssertFalse(state.beginLighting())
        state.receive(CandleState(count: 1, isLitToday: true))
        XCTAssertFalse(state.beginLighting())
        XCTAssertFalse(state.isLighting)
        state.receive(CandleState(count: 1, isLitToday: false))
        XCTAssertTrue(state.beginLighting())
    }

    func testSecondTapWhileWriteIsPendingDoesNotIncrementAgain() async throws {
        remote.beforeCommit = { [unowned self] in
            try await self.repository.lightCandle(veteranId: Self.veteranId)
        }
        try await repository.lightCandle(veteranId: Self.veteranId)
        XCTAssertEqual(remote.counts.value[Self.veteranId], 1)
    }

    func testOtherVeteranCanBeLitWhileWriteIsPending() async throws {
        let otherId = "11"
        remote.beforeCommit = { [unowned self] in
            try await self.repository.lightCandle(veteranId: otherId)
        }
        try await repository.lightCandle(veteranId: Self.veteranId)
        XCTAssertEqual(remote.counts.value, [Self.veteranId: 1, otherId: 1])
    }

    func testFailedWriteAllowsRetry() async throws {
        remote.beforeCommit = { throw URLError(.notConnectedToInternet) }
        do {
            try await repository.lightCandle(veteranId: Self.veteranId)
            XCTFail("Expected write failure")
        } catch let error as URLError {
            XCTAssertEqual(error.code, .notConnectedToInternet)
        }
        XCTAssertNil(local.lastLitDate(veteranId: Self.veteranId))
        try await repository.lightCandle(veteranId: Self.veteranId)
        XCTAssertEqual(remote.counts.value[Self.veteranId], 1)
    }

    func testCandleCanBeLitOnlyOncePerDay() async throws {
        try await repository.lightCandle(veteranId: Self.veteranId)
        try await repository.lightCandle(veteranId: Self.veteranId)
        let state = try await repository.candleStatePublisher(veteranId: Self.veteranId).firstValue()
        XCTAssertEqual(state.count, 1)
        XCTAssertTrue(state.isLitToday)
    }

    func testCandleCanBeLitAgainNextDay() async throws {
        try await repository.lightCandle(veteranId: Self.veteranId)
        now = ISO8601DateFormatter().date(from: "2026-05-10T08:00:00Z") ?? Date()
        let nextDay = try await repository.candleStatePublisher(veteranId: Self.veteranId).firstValue()
        XCTAssertFalse(nextDay.isLitToday)
        try await repository.lightCandle(veteranId: Self.veteranId)
        let state = try await repository.candleStatePublisher(veteranId: Self.veteranId).firstValue()
        XCTAssertEqual(state.count, 2)
    }
}

private final class FakeCandlesRemote: CandlesRemoteDataSource {
    var beforeCommit: (() async throws -> Void)?
    let counts = CurrentValueSubject<[String: Int64], Error>([:])

    func candlesPublisher(veteranId: String) -> AnyPublisher<Int64, Error> {
        return counts.map { return $0[veteranId] ?? 0 }.eraseToAnyPublisher()
    }

    func lightCandle(veteranId: String) async throws {
        let action = beforeCommit
        beforeCommit = nil
        try await action?()
        var value = counts.value
        value[veteranId, default: 0] += 1
        counts.send(value)
    }
}

private final class FakeCandlesLocal: CandlesLocalDataSource {
    let dates = CurrentValueSubject<[String: String], Never>([:])

    func lastLitDatePublisher(veteranId: String) -> AnyPublisher<String?, Never> {
        return dates.map { return $0[veteranId] }.eraseToAnyPublisher()
    }

    func lastLitDate(veteranId: String) -> String? {
        return dates.value[veteranId]
    }

    func saveLastLitDate(veteranId: String, date: String) {
        var value = dates.value
        value[veteranId] = date
        dates.send(value)
    }
}
