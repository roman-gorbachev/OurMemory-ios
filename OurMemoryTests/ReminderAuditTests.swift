import Combine
import UserNotifications
import XCTest
@testable import OurMemory

@MainActor
final class ReminderAuditTests: XCTestCase {
    private final class Center: AnniversaryCenter {
        var ids = [ReminderNotifications.victoryDayId]
        var onFirstAdd: (() -> Void)?
        var permissionChecks = 0

        func authorized() async -> Bool {
            permissionChecks += 1
            return true
        }

        func identifiers() async -> [String] { return ids }

        func remove(_ ids: [String]) {
            self.ids.removeAll { return ids.contains($0) }
        }

        func schedule(_ request: UNNotificationRequest) async throws {
            onFirstAdd?()
            onFirstAdd = nil
            await Task.yield()
            ids.append(request.identifier)
        }
    }

    private final class Favorites: FavoritesRepository {
        let values = CurrentValueSubject<Set<String>, Never>(["1"])
        func favoritesPublisher() -> AnyPublisher<Set<String>, Never> { return values.eraseToAnyPublisher() }
        func syncErrors() -> AnyPublisher<Bool, Never> { return Just(false).eraseToAnyPublisher() }
        func reconnect() {}
        func toggle(veteranId: String) async throws {}
    }

    func testDisabledRemindersDoNotCheckAuthorization() async throws {
        let name = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = SettingsRepositoryImpl(preferences: PreferencesStore(defaults: defaults))
        settings.setFavoriteReminders(isEnabled: false)
        let center = Center()
        let scheduler = FavoriteAnniversaryScheduler(center: center, veteransRepository: FakeVeteransRepository(),
            favoritesRepository: Favorites(), settingsRepository: settings)
        scheduler.start()
        await scheduler.waitUntilIdle()
        XCTAssertEqual(center.permissionChecks, 0)
        XCTAssertEqual(center.ids, [ReminderNotifications.victoryDayId])
    }

    func testAccountChangeDuringAddRemovesOldReminder() async throws {
        let name = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let favorites = Favorites()
        let center = Center()
        let veterans = FakeVeteransRepository(veterans: [Veteran(id: "1", birthDate: "1900-01-01")])
        let settings = SettingsRepositoryImpl(preferences: PreferencesStore(defaults: defaults))
        let scheduler = FavoriteAnniversaryScheduler(center: center, veteransRepository: veterans,
            favoritesRepository: favorites, settingsRepository: settings)
        center.onFirstAdd = { favorites.values.send([]) }
        scheduler.start()
        await scheduler.waitUntilIdle()
        await scheduler.waitUntilIdle()
        XCTAssertNil(center.onFirstAdd)
        XCTAssertEqual(center.ids, [ReminderNotifications.victoryDayId])
    }
}
