import Foundation

nonisolated struct QuestRoute: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let titleRu: String
    let titleBe: String
    let stops: [QuestStop]
}
