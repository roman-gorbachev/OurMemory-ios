import Combine
import FirebaseAppCheck
import FirebaseDatabase
import Foundation

final class ContentCountsRepository {
    private let root: DatabaseReference
    private static let success = 200
    private var pending: [String: Task<Int, Error>] = [:]

    init(root: DatabaseReference) {
        self.root = root
    }

    func count(_ node: String) async throws -> Int {
        if let task = pending[node] { return try await task.value }
        let task = Task { [root] in
            let reference = root.child(node)
            #if EMULATOR
            return Int(try await reference.getData().childrenCount)
            #else
            guard let url = URL(string: reference.url + ".json?shallow=true"), url.scheme == "https" else {
                throw URLError(.badURL)
            }
            var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
            let token = try await AppCheck.appCheck().token(forcingRefresh: false)
            request.setValue(token.token, forHTTPHeaderField: "X-Firebase-AppCheck")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == Self.success else { throw URLError(.badServerResponse) }
            let keys = try JSONDecoder().decode([String: Bool]?.self, from: data)
            return keys?.count ?? 0
            #endif
        }
        pending[node] = task
        defer { pending[node] = nil }
        return try await task.value
    }

    func queue(_ node: String, status: String) -> AnyPublisher<Int?, Never> {
        return root.child(node).queryOrdered(byChild: "status").queryEqual(toValue: status)
            .valuePublisher().map { return Optional(Int($0.childrenCount)) }.retry(1)
            .replaceError(with: nil).eraseToAnyPublisher()
    }
}
