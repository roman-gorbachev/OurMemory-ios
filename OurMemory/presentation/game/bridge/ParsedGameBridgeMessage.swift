import Foundation

nonisolated enum ParsedGameBridgeMessage: Sendable {
    case valid(GameBridgeEnvelope)
    case invalid(error: GameBridgeError, requestId: String?)
}
