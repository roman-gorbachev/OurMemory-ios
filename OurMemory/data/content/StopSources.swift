import Foundation

nonisolated enum StopSources {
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
