import Foundation

protocol AccountDataCleanupDataSource: AnyObject {
    func deleteUserData(uid: String, email: String) async throws
}
