import Foundation

enum AudioFileCopier {
    nonisolated static let directory = FileManager.default.temporaryDirectory.appendingPathComponent("OurMemoryDrafts", isDirectory: true)

    static func temporaryCopy(of url: URL) throws -> URL {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer {
            if hasAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let destination = directory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(url.pathExtension)
        try FileManager.default.copyItem(at: url, to: destination)
        return destination
    }
}
