import Foundation

nonisolated enum FirebaseKeyValidator {
    private static let limit = 768
    private static let invalid = CharacterSet(charactersIn: ".#$[]/").union(.controlCharacters)

    static func isValid(_ key: String) -> Bool {
        return !key.isBlank && key.utf8.count <= limit && key.rangeOfCharacter(from: invalid) == nil
    }
}
