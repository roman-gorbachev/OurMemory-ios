import Foundation

nonisolated struct GameBridgeEnvelope: Sendable {
    let protocolVersion: Int
    let id: String?
    let type: String
    let payloadData: Data?
}
