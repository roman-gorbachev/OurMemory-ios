import Foundation

protocol VeteranAliasSource: AnyObject {
    func aliases() async throws -> [String: String]
}
