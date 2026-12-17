import Foundation

nonisolated enum RequestsState: Equatable {
    case loading
    case loaded([MyRequest])
    case failed
}
