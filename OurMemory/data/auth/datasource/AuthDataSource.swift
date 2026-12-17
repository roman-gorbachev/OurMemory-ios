import Combine
import Foundation

protocol AuthDataSource: AnyObject {
    func userPublisher() -> AnyPublisher<AuthUser?, Never>
    func isAdminPublisher(uid: String) -> AnyPublisher<Bool, Never>
    func isSuperAdminPublisher(uid: String) -> AnyPublisher<Bool, Never>
    func isAdmin(uid: String) async throws -> Bool
    func signIn(email: String, password: String) async throws -> AuthUser?
    func signOut() throws
    var currentUid: String? { get }
}
