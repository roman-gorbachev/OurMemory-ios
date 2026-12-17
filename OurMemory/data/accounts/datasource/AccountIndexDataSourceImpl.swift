import FirebaseDatabase
import FirebaseAuth
import Foundation

final class AccountIndexDataSourceImpl: AccountIndexDataSource {
    private static let uidField = "uid"
    private static let emailField = "email"

    private var registered: String?
    private var active = Set<String>()
    private let root: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
    }

    func resetRegistration() { registered = nil }

    func register(uid: String, email: String) async throws {
        let key = uid + "/" + AccountKeys.forEmail(email)
        guard Auth.auth().currentUser?.uid == uid, registered != key, active.insert(key).inserted else { return }
        defer { active.remove(key) }
        try await root.child(DatabaseNodes.accounts)
            .child(AccountKeys.forEmail(email))
            .setValue([Self.uidField: uid, Self.emailField: email])
        if Auth.auth().currentUser?.uid == uid { registered = key }
    }
}
