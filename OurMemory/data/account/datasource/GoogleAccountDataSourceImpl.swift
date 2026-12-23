import Combine
import FirebaseAuth
import FirebaseDatabase
import Foundation

final class GoogleAccountDataSourceImpl: GoogleAccountDataSource {
    private static let googleProviderId = "google.com"

    private var pending: (String, AuthCredential)?
    private let auth: Auth
    private let accountVersion = CurrentValueSubject<Int, Never>(0)

    private let root: DatabaseReference

    init(auth: Auth, root: DatabaseReference) {
        self.root = root
        self.auth = auth
    }

    func accountPublisher() -> AnyPublisher<VisitorAccount?, Never> {
        return auth.userPublisher()
            .combineLatest(accountVersion)
            .map { [weak self] user, _ in return user.flatMap { return self?.visitorAccount(from: $0) } }
            .removeDuplicates()
            .eraseToAnyPublisher()
    }

    func currentAccount() -> VisitorAccount? {
        return auth.currentUser.flatMap { return visitorAccount(from: $0) }
    }

    func signInWithGoogle(idToken: String, accessToken: String) async throws -> VisitorAccount? {
        pending = nil
        let previous = auth.currentUser
        let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
        let user: User?
        do {
            if let current = auth.currentUser, current.isAnonymous {
                user = try await current.link(with: credential).user
            } else {
                user = try await auth.signIn(with: credential).user
            }
        } catch let error as NSError where error.code == AuthErrorCode.credentialAlreadyInUse.rawValue {
            let updated = error.userInfo[AuthErrorUserInfoUpdatedCredentialKey] as? AuthCredential ?? credential
            guard let previous, previous.isAnonymous, previous.uid == auth.currentUser?.uid else { return nil }
            let hasRecords = (try? await hasGuestRecords(previous.uid)) ?? true
            guard auth.currentUser?.uid == previous.uid, auth.currentUser?.isAnonymous == true else { return nil }
            pending = (previous.uid, updated)
            if hasRecords { throw CancellationError() }
            return await confirmSwitch(true)
        } catch {
            user = nil
        }
        _ = try? await user?.getIDTokenResult(forcingRefresh: true)
        accountVersion.send(accountVersion.value + 1)
        return user.flatMap { return visitorAccount(from: $0) }
    }

    private func hasGuestRecords(_ uid: String) async throws -> Bool {
        for node in [DatabaseNodes.submissions, DatabaseNodes.feedback] {
            let records = try await root.child(node).queryOrdered(byChild: "authorUid")
                .queryEqual(toValue: uid).queryLimited(toFirst: Self.sampleSize).getData()
            if records.exists() { return true }
        }
        return false
    }

    private static let sampleSize: UInt = 1

    func confirmSwitch(_ accept: Bool) async -> VisitorAccount? {
        let request = pending
        pending = nil
        guard accept, let (uid, credential) = request, auth.currentUser?.uid == uid,
              auth.currentUser?.isAnonymous == true,
              let user = try? await auth.signIn(with: credential).user else { return nil }
        accountVersion.send(accountVersion.value + 1)
        return visitorAccount(from: user)
    }

    func reauthenticateWithGoogle(idToken: String, accessToken: String) async -> VisitorAccount? {
        guard let current = auth.currentUser, !current.isAnonymous else {
            return nil
        }
        let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
        do {
            _ = try await current.reauthenticate(with: credential)
            _ = try await current.getIDTokenResult(forcingRefresh: true)
            return visitorAccount(from: current)
        } catch {
            return nil
        }
    }

    func deleteCurrentUser() async throws {
        pending = nil
        try await auth.currentUser?.delete()
        accountVersion.send(accountVersion.value + 1)
    }

    func signOut() throws {
        pending = nil
        try auth.signOut()
        accountVersion.send(accountVersion.value + 1)
    }

    private func visitorAccount(from user: User) -> VisitorAccount? {
        guard let google = user.providerData.first(where: { return $0.providerID == Self.googleProviderId }) else {
            return nil
        }
        let name = user.displayName ?? ""
        let email = user.email ?? ""
        return VisitorAccount(
            uid: user.uid,
            name: name.isEmpty ? google.displayName ?? "" : name,
            email: email.isEmpty ? google.email ?? "" : email,
            photoUrl: (user.photoURL ?? google.photoURL)?.absoluteString ?? ""
        )
    }
}
