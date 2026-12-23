import FirebaseDatabase
import Foundation

final class AccountDataCleanupDataSourceImpl: AccountDataCleanupDataSource {
    private let root: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
    }

    func deleteUserData(uid: String, email: String) async throws {
        var updates: [String: Any] = [
            "\(DatabaseNodes.users)/\(uid)": NSNull(),
            "\(DatabaseNodes.gameLeaderboard)/\(uid)": NSNull()
        ]
        if !email.isEmpty {
            updates["\(DatabaseNodes.accounts)/\(AccountKeys.forEmail(email))"] = NSNull()
        }
        try await root.updateChildValues(updates)
    }
}
