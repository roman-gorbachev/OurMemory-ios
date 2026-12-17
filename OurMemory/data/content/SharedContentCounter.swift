import Foundation

final class SharedContentCounter {
    private let fetch: (String) async throws -> Int
    private var pending: [String: Task<Int, Error>] = [:]

    init(fetch: @escaping (String) async throws -> Int) {
        self.fetch = fetch
    }

    func count(_ node: String) async throws -> Int {
        if let task = pending[node] { return try await task.value }
        let task = Task { [fetch] in return try await fetch(node) }
        pending[node] = task
        defer { pending[node] = nil }
        return try await task.value
    }
}
