import Foundation

final class RouteQuestsLocalDataSourceImpl: RouteQuestsLocalDataSource {
    private static let fileName = "route_quests.json"

    private let rootDirectory: URL?

    init(rootDirectory: URL? = Bundle.main.url(forResource: GameBridgeProtocol.bundleFolderName, withExtension: nil)) {
        self.rootDirectory = rootDirectory
    }

    func loadRoutes() -> [QuestRoute] {
        guard let fileUrl = rootDirectory?.appendingPathComponent(Self.fileName),
              let data = try? Data(contentsOf: fileUrl),
              let routes = try? JSONDecoder().decode([QuestRoute].self, from: data) else {
            return []
        }
        return routes
    }
}
