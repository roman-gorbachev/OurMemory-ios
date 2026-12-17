import Combine
import Foundation

protocol MyRequestsRepository: AnyObject {
    func statePublisher() -> AnyPublisher<RequestsState, Never>
    func retry()
    func unseenCountPublisher() -> AnyPublisher<Int, Never>
    func markSeen(_ requests: [MyRequest])
}
