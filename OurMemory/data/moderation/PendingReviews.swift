import CryptoKit
import Foundation

final class PendingReviews {
    private let defaults: UserDefaults
    private var keys: [String: String] = [:]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    private func digest(_ input: String) -> String {
        return Data(SHA256.hash(data: Data(input.utf8))).base64EncodedString()
    }

    func operation(uid: String, id: String, decision: String) -> String {
        let key = "pendingReview/" + digest(uid + "/" + id)
        let fingerprint = digest(decision)
        if let saved = defaults.dictionary(forKey: key),
           saved["digest"] as? String == fingerprint, let prior = saved["operation"] as? String {
            keys[prior] = key
            return prior
        }
        let operation = UUID().uuidString
        defaults.set(["digest": fingerprint, "operation": operation], forKey: key)
        keys[operation] = key
        return operation
    }

    func finish(id: String, operation: String) {
        guard let key = keys.removeValue(forKey: operation),
              defaults.dictionary(forKey: key)?["operation"] as? String == operation else { return }
        defaults.removeObject(forKey: key)
    }
}
