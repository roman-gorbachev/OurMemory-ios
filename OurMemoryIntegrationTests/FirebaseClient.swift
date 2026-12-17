#if EMULATOR
import FirebaseAuth
import FirebaseCore
import FirebaseDatabase
import FirebaseStorage
import XCTest
@testable import OurMemory

@MainActor
final class FirebaseClient {
    let auth: Auth
    let storage: Storage
    let root: DatabaseReference
    let uid: String

    init(_ role: String) async throws {
        guard Bundle.main.bundleIdentifier == "com.gorman.ourmemory.emulator",
              ProcessInfo.processInfo.environment["OURMEMORY_UNIT_TESTS"] == "1" else {
            throw URLError(.badURL)
        }
        let app = try FirebaseEmulatorSetup.client(named: "integration-" + role)
        guard app.options.projectID == "demo-ourmemory" else { throw URLError(.badURL) }
        let session = Auth.auth(app: app)
        let result = try await session.signIn(withEmail: role + "@example.test", password: "local-only-123")
        auth = session
        uid = result.user.uid
        root = Database.database(app: app).reference(withPath: DatabaseNodes.root)
        storage = Storage.storage(app: app)
    }

    var moderation: ModerationDataSourceImpl {
        return ModerationDataSourceImpl(auth: auth, storage: storage, root: root)
    }

    func edit() -> EditSession {
        return EditSession(root: root, currentUid: { [auth] in return auth.currentUser?.uid })
    }
}
#endif
