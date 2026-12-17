#if EMULATOR
import FirebaseAuth
import FirebaseCore
import FirebaseDatabase
import FirebaseStorage

enum FirebaseEmulatorSetup {
    private static let host = "127.0.0.1"
    private static let authPort = 9099
    private static let databasePort = 9000
    private static let storagePort = 9199
    private static let project = "demo-ourmemory"

    static func configure() {
        let options = FirebaseOptions(googleAppID: "1:123456789:ios:abcdef1234567890", gcmSenderID: "123456789")
        options.projectID = project
        options.apiKey = "demo-ourmemory"
        options.databaseURL = "https://demo-ourmemory-default-rtdb.firebaseio.com"
        options.storageBucket = "demo-ourmemory.appspot.com"
        FirebaseApp.configure(options: options)
        precondition(FirebaseApp.app()?.options.projectID == project)
        Auth.auth().useEmulator(withHost: host, port: authPort)
        Database.database().useEmulator(withHost: host, port: databasePort)
        Storage.storage().useEmulator(withHost: host, port: storagePort)
    }
}
#endif
