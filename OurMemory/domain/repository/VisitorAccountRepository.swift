import Combine
import Foundation

protocol VisitorAccountRepository: AnyObject {
    func accountPublisher() -> AnyPublisher<VisitorAccount?, Never>
    func signInWithGoogle(idToken: String, accessToken: String) async -> GoogleSignInResult
    func deleteAccount(idToken: String, accessToken: String) async -> AccountDeletionResult
    func confirmSwitch(_ accept: Bool) async -> Bool
    func importOptions() -> Set<String>
    func importFavorites(_ ids: Set<String>, uid: String) async throws
    func signOut() throws
}
