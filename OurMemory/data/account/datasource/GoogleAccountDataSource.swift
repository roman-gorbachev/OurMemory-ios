import Combine
import Foundation

protocol GoogleAccountDataSource: AnyObject {
    func accountPublisher() -> AnyPublisher<VisitorAccount?, Never>
    func currentAccount() -> VisitorAccount?
    func signInWithGoogle(idToken: String, accessToken: String) async throws -> VisitorAccount?
    func reauthenticateWithGoogle(idToken: String, accessToken: String) async -> VisitorAccount?
    func deleteCurrentUser() async throws
    func confirmSwitch(_ accept: Bool) async -> VisitorAccount?
    func signOut() throws
}
