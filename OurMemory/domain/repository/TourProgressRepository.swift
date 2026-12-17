import Combine
import Foundation

protocol TourProgressRepository: AnyObject {
    func progressPublisher() -> AnyPublisher<[String: Set<TourStopKey>], Never>
    func toggleStop(tourId: String, key: TourStopKey)
    func legacy(_ id: String) -> Set<Int>?
    func migrate(_ id: String, keys: Set<TourStopKey>)
    func reset(tourId: String)
}
