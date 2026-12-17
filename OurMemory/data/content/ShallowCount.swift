import Foundation

enum ShallowCount {
    private static let success = 200

    static func fetch(
        _ reference: String,
        token: () async throws -> String,
        send: (URLRequest) async throws -> (Data, URLResponse)
    ) async throws -> Int {
        guard let url = URL(string: reference + ".json?shallow=true"), url.scheme == "https",
              url.host != nil else { throw URLError(.badURL) }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        let value = try await token()
        guard !value.isBlank else { throw URLError(.userAuthenticationRequired) }
        request.setValue(value, forHTTPHeaderField: "X-Firebase-AppCheck")
        let (data, response) = try await send(request)
        guard (response as? HTTPURLResponse)?.statusCode == success else { throw URLError(.badServerResponse) }
        let keys = try JSONDecoder().decode([String: Bool]?.self, from: data)
        return keys?.count ?? 0
    }
}
