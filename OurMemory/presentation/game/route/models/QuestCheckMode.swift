import Foundation

nonisolated enum QuestCheckMode: Hashable, Sendable {
    static let qrPoints = 40
    static let remotePoints = 20

    case qr
    case remote

    var points: Int {
        switch self {
        case .qr:
            return Self.qrPoints
        case .remote:
            return Self.remotePoints
        }
    }
}
