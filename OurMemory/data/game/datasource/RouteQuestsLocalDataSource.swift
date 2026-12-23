import Foundation

protocol RouteQuestsLocalDataSource: AnyObject {
    func loadRoutes() -> [QuestRoute]
}
