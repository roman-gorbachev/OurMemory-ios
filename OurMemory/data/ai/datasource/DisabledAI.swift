#if EMULATOR
import Foundation

nonisolated final class DisabledAI: AiDataSource {
    func generate(_ request: AiRequest) async throws -> String {
        throw URLError(.notConnectedToInternet)
    }
}
#endif
