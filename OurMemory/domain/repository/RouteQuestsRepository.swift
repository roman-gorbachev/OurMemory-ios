import Foundation

protocol RouteQuestsRepository: AnyObject {
    func loadRoutes() -> [QuestRoute]
}
