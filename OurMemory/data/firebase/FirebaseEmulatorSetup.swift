#if EMULATOR
import FirebaseAppCheck
import FirebaseAuth
import Foundation
import FirebaseCore
import FirebaseDatabase
import FirebaseStorage

enum FirebaseEmulatorSetup {
    private nonisolated final class LocalProvider: NSObject, AppCheckProviderFactory, AppCheckProvider {
        func createProvider(with app: FirebaseApp) -> AppCheckProvider? {
            precondition(app.options.projectID == "demo-ourmemory")
            return self
        }

        func getToken(completion handler: @escaping (AppCheckToken?, Error?) -> Void) {
            handler(AppCheckToken(token: "demo-ourmemory", expirationDate: .distantFuture), nil)
        }
    }

    private static let installProvider: Void = AppCheck.setAppCheckProviderFactory(LocalProvider())
    private static let host = "127.0.0.1"
    private static let authPort = 9099
    private static let databasePort = 9000
    private static let storagePort = 9199
    private static let project = "demo-ourmemory"

    private static func options() -> FirebaseOptions {
        _ = installProvider
        let options = FirebaseOptions(googleAppID: "1:123456789:ios:abcdef1234567890", gcmSenderID: "123456789")
        options.projectID = project
        options.apiKey = "demo-ourmemory"
        options.databaseURL = "https://demo-ourmemory-default-rtdb.firebaseio.com"
        options.storageBucket = "demo-ourmemory.appspot.com"
        return options
    }

    static func client(named name: String) throws -> FirebaseApp {
        if let app = FirebaseApp.app(name: name) {
            guard app.options.projectID == project else { throw URLError(.badURL) }
            return app
        }
        FirebaseApp.configure(name: name, options: options())
        guard let app = FirebaseApp.app(name: name), app.options.projectID == project else { throw URLError(.badURL) }
        Auth.auth(app: app).useEmulator(withHost: host, port: authPort)
        Database.database(app: app).useEmulator(withHost: host, port: databasePort)
        Storage.storage(app: app).useEmulator(withHost: host, port: storagePort)
        return app
    }

    static func configure() {
        FirebaseApp.configure(options: options())
        precondition(FirebaseApp.app()?.options.projectID == project)
        Auth.auth().useEmulator(withHost: host, port: authPort)
        Database.database().useEmulator(withHost: host, port: databasePort)
        Storage.storage().useEmulator(withHost: host, port: storagePort)
    }
}
#endif
