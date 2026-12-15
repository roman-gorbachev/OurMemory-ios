import Foundation

final class PendingReviews {
    private var owner: String?
    private var pending: [String: (decision: AnyHashable, operation: String)] = [:]

    func operation(uid: String, id: String, decision: AnyHashable) -> String {
        if owner != uid {
            pending.removeAll()
            owner = uid
        }
        if let prior = pending[id], prior.decision == decision { return prior.operation }
        let operation = UUID().uuidString
        pending[id] = (decision, operation)
        return operation
    }

    func finish(id: String, operation: String) {
        if pending[id]?.operation == operation { pending.removeValue(forKey: id) }
    }
}
