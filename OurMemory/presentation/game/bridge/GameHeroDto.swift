import Foundation

nonisolated struct GameHeroDto: Sendable {
    let id: String
    let fullName: String
    let years: String
    let category: String
    let baseInfo: String
    let baseInfoBe: String?
    let rewardIds: [Int]
    let portraitUrl: String

    func toDictionary() -> [String: Any] {
        var dict: [String: Any] = [
            "id": id,
            "fullName": fullName,
            "years": years,
            "category": category,
            "baseInfo": baseInfo,
            "rewardIds": rewardIds,
            "portraitUrl": portraitUrl
        ]
        if let baseInfoBe {
            dict["baseInfoBe"] = baseInfoBe
        }
        return dict
    }
}
