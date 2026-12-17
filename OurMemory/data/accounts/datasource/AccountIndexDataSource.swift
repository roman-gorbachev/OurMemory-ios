import Foundation

protocol AccountIndexDataSource: AnyObject {
    func resetRegistration()
    func register(uid: String, email: String) async throws
}

extension AccountIndexDataSource {
    func resetRegistration() {}
}
