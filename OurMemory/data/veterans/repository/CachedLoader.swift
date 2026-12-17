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
            let value = try await task.value
            guard self.task == task else { throw CancellationError() }
            return value
        }
        let newTask = Task { [load] in return try await load() }
        task = newTask
        do {
            let value = try await newTask.value
            guard task == newTask else { throw CancellationError() }
            expiry = now().advanced(by: lifetime)
            return value
        } catch {
            if task == newTask {
                task = nil
            }
            throw error
        }
    }

    func invalidate() {
        task?.cancel()
        expiry = nil
        task = nil
    }
}
