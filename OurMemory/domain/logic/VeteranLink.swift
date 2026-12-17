import Foundation

nonisolated enum VeteranLink {
    static let baseUrl = "https://chatroom-85fb8.web.app/veteran"
    private static let pathCount = 3

    static func url(forVeteranId veteranId: String) -> URL? {
        guard FirebaseKeyValidator.isValid(veteranId) else { return nil }
        return URL(string: baseUrl)?.appendingPathComponent(veteranId)
    }

    static func parseVeteranId(_ rawValue: String) -> String? {
        guard let parts = URLComponents(string: rawValue.trimmed),
              parts.scheme?.lowercased() == "https", parts.host?.lowercased() == URL(string: baseUrl)?.host,
              parts.user == nil, parts.password == nil, parts.port == nil else { return nil }
        var path = parts.percentEncodedPath
        if path.last == "/" { path.removeLast() }
        let segments = path.components(separatedBy: "/")
        guard segments.count == pathCount, path.hasPrefix("/veteran/"),
              let id = segments.last?.removingPercentEncoding, FirebaseKeyValidator.isValid(id) else { return nil }
        return id
    }
}
