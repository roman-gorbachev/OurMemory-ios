import Foundation

final class RouteQuestsRepositoryImpl: RouteQuestsRepository {
    private let localDataSource: RouteQuestsLocalDataSource

    init(localDataSource: RouteQuestsLocalDataSource) {
        self.localDataSource = localDataSource
    }

    func loadRoutes() -> [QuestRoute] {
        return localDataSource.loadRoutes()
    }
}
