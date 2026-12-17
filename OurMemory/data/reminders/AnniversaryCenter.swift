import UserNotifications

protocol AnniversaryCenter: AnyObject {
    func authorized() async -> Bool
    func identifiers() async -> [String]
    func remove(_ ids: [String])
    func schedule(_ request: UNNotificationRequest) async throws
}

extension UNUserNotificationCenter: AnniversaryCenter {
    func authorized() async -> Bool {
        return await ReminderNotifications.isAuthorized(self)
    }

    func identifiers() async -> [String] {
        return await pendingNotificationRequests().map { return $0.identifier }
    }

    func remove(_ ids: [String]) {
        removePendingNotificationRequests(withIdentifiers: ids)
    }

    func schedule(_ request: UNNotificationRequest) async throws {
        try await add(request)
    }
}
