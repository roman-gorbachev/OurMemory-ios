import Foundation

nonisolated enum StopSources {
    static func canEdit(_ stop: [String: Any], languages: Set<String>) -> Bool {
        guard let id = stop["burialId"] as? String,
              !id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              validContent(stop) else { return false }
        guard let raw = stop["translations"] else { return true }
        guard let translations = raw as? [String: Any] else { return false }
        for language in languages where language != "ru" {
            guard let value = translations[language] else { continue }
            guard let content = value as? [String: Any], validContent(content) else { return false }
        }
        return true
    }

    private static func validContent(_ content: [String: Any]) -> Bool {
        return ["text", "audioUrl"].allSatisfy { return content[$0] == nil || content[$0] is String }
    }

    static func rebase(_ original: [String], _ current: [String], _ indices: [Int?]) throws -> [Int?] {
        let keys = Set(original)
        guard keys.count == original.count, keys.count == current.count, keys == Set(current),
              !keys.contains(where: { return $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            throw CocoaError(.coderReadCorrupt)
        }
        let positions = Dictionary(uniqueKeysWithValues: current.enumerated().map { return ($0.element, $0.offset) })
        return try indices.map { source in
            guard let source else { return nil }
            guard original.indices.contains(source) else { throw CocoaError(.coderReadCorrupt) }
            return positions[original[source]]
        }
    }
}
