import Foundation

nonisolated struct QuestRoute: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let titleRu: String
    let titleBe: String
    let subtitleRu: String
    let subtitleBe: String
    let stops: [QuestStop]
}
