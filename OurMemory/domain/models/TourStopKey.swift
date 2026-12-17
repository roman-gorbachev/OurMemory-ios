import Foundation

nonisolated struct TourStopKey: Hashable, Codable, Sendable {
    let burialId: String
    let occurrence: Int

    static func keys(_ ids: [String]) -> [TourStopKey] {
        var occurrences: [String: Int] = [:]
        return ids.map { id in
            let index = occurrences[id, default: 0]
            occurrences[id] = index + 1
            return TourStopKey(burialId: id, occurrence: index)
        }
    }
}
