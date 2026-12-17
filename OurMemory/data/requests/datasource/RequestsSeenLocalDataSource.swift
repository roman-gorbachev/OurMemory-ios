import Foundation

final class RequestsSeenLocalDataSource {
    private let preferences: PreferencesStore

    init(preferences: PreferencesStore) {
        self.preferences = preferences
    }

    private func key(_ uid: String, _ request: MyRequest) -> String {
        let kind = request.kind == .submission ? "submission" : "feedback"
        return "read_v2/" + uid + "/" + kind + "/" + request.id
    }

    func count(uid: String, requests: [MyRequest]) -> Int {
        return preferences.read { defaults in
            return requests.filter { item in
                return item.reviewedAt > defaults.integer(forKey: self.key(uid, item))
            }.count
        }
    }

    func mark(uid: String, requests: [MyRequest]) {
        preferences.edit { defaults in
            for item in requests {
                let name = key(uid, item)
                if item.reviewedAt > defaults.integer(forKey: name) {
                    defaults.set(item.reviewedAt, forKey: name)
                }
            }
        }
    }
}
