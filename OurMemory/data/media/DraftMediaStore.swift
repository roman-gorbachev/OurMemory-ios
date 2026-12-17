import Foundation

final class DraftMediaStore {
    typealias Upload = (MediaRepository, String) async throws -> String
    private var requests: [String: Upload] = [:]
    private var uploaded: [String: String] = [:]
    private var copies = Set<URL>()

    func photo(_ data: Data) throws -> String {
        let directory = AudioFileCopier.directory
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(UUID().uuidString + ".jpg")
        try data.write(to: url, options: .atomic)
        return add({ repository, folder in
            return try await repository.uploadPhoto(Data(contentsOf: url), folder: folder)
        }, copy: url)
    }

    func add(_ request: @escaping Upload, copy: URL? = nil) -> String {
        let token = copy?.absoluteString ?? "draft:" + UUID().uuidString
        if let copy { copies.insert(copy) }
        requests[token] = request
        return token
    }

    func resolve(_ token: String, using repository: MediaRepository, folder: String) async throws -> String {
        if let url = uploaded[token] { return url }
        guard let request = requests[token] else {
            guard !token.hasPrefix("draft:"), !token.hasPrefix("file:") else { throw CocoaError(.fileNoSuchFile) }
            return token
        }
        try Task.checkCancellation()
        let url = try await request(repository, folder)
        uploaded[token] = url
        return url
    }

    func retain(_ tokens: Set<String>) {
        for token in Set(requests.keys).subtracting(tokens) {
            requests.removeValue(forKey: token)
            uploaded.removeValue(forKey: token)
            if let url = URL(string: token), copies.remove(url) != nil,
               url.deletingLastPathComponent().standardizedFileURL.path == AudioFileCopier.directory.standardizedFileURL.path {
                try? FileManager.default.removeItem(at: url)
            }
        }
    }

    deinit {
        for file in copies where file.deletingLastPathComponent().standardizedFileURL.path == AudioFileCopier.directory.standardizedFileURL.path {
            try? FileManager.default.removeItem(at: file)
        }
    }
}
