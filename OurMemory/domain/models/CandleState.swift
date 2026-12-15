import Foundation

nonisolated struct CandleState: Hashable, Sendable {
    var count: Int64 = 0
    var isLitToday = false
    var isLighting = false

    mutating func beginLighting() -> Bool {
        guard !isLighting, !isLitToday else { return false }
        isLighting = true
        return true
    }

    mutating func receive(_ state: CandleState) {
        count = state.count
        isLitToday = state.isLitToday
        if isLitToday { isLighting = false }
    }
}
