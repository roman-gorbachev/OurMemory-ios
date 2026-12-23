import Foundation

nonisolated struct QuestStop: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let veteranId: String
    let burialId: String
    let nameRu: String
    let nameBe: String
    let years: String
    let latitude: Double
    let longitude: Double
    let storyRu: String
    let storyBe: String
    let questionRu: String
    let questionBe: String
    let optionsRu: [String]
    let optionsBe: [String]
    let correctIndex: Int
}
