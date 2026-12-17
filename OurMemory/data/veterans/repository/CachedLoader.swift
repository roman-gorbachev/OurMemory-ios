import Foundation

final class CachedLoader<Value> {
    private let lifetime = Duration.seconds(60)
    private let now: () -> ContinuousClock.Instant
    private var expiry: ContinuousClock.Instant?
    private let load: () async throws -> Value
    private var task: Task<Value, Error>?

    init(now: @escaping () -> ContinuousClock.Instant = { return .now }, load: @escaping () async throws -> Value) {
        self.now = now
        self.load = load
    }

    func value() async throws -> Value {
        if let expiry, now() >= expiry { invalidate() }
        if let task {
            return try await task.value
        }
        let newTask = Task { return try await load() }
        task = newTask
        do {
            let value = try await newTask.value
            if task == newTask { expiry = now().advanced(by: lifetime) }
            return value
        } catch {
            if task == newTask {
                task = nil
            }
            throw error
        }
    }

    func invalidate() {
        expiry = nil
        task = nil
    }
}
