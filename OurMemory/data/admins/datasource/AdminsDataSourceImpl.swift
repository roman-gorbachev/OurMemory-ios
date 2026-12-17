import Combine
import FirebaseDatabase
import Foundation

final class AdminsDataSourceImpl: AdminsDataSource {
    private static let uidField = "uid"
    private static let emailField = "email"

    private let root: DatabaseReference
    private let admins: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
        admins = root.child(DatabaseNodes.admins)
    }

    func adminUidsPublisher() -> AnyPublisher<Set<String>, Error> {
        return admins.valuePublisher()
            .map { return Set($0.childSnapshots.map(\.key)) }
            .eraseToAnyPublisher()
    }

    func superAdminUidsPublisher() -> AnyPublisher<Set<String>, Error> {
        return root.child(DatabaseNodes.superAdmins).valuePublisher()
            .map { return Set($0.childSnapshots.map(\.key)) }
            .eraseToAnyPublisher()
    }

    func accountEmailsPublisher() -> AnyPublisher<[String: String], Error> {
        let accounts = root.child(DatabaseNodes.accounts)
        return adminUidsPublisher().combineLatest(superAdminUidsPublisher())
            .map { admins, supers -> AnyPublisher<[String: String], Error> in
                let requests = admins.union(supers).map { uid in
                    return accounts.queryOrdered(byChild: Self.uidField).queryEqual(toValue: uid)
                        .valuePublisher().map { snapshot in
                            return (uid, snapshot.childSnapshots.first?.childSnapshot(forPath: Self.emailField).value as? String ?? "")
                        }
                }
                return Publishers.MergeMany(requests).scan([String: String]()) { prior, entry in
                    var next = prior
                    next[entry.0] = entry.1
                    return next
                }.prepend([:]).eraseToAnyPublisher()
            }.switchToLatest().eraseToAnyPublisher()
    }

    func findUid(email: String) async throws -> String? {
        let snapshot = try await root.child(DatabaseNodes.accounts)
            .child(AccountKeys.forEmail(email))
            .child(Self.uidField)
            .getData()
        return snapshot.value as? String
    }

    func isAdmin(uid: String) async throws -> Bool {
        return try await admins.child(uid).getData().exists()
    }

    func setAdmin(uid: String) async throws {
        try await admins.child(uid).setValue(true)
    }

    func removeAdmin(uid: String) async throws {
        try await admins.child(uid).removeValue()
    }
}
