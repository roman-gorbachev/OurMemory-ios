import Foundation

nonisolated enum LeaderboardNicknameValidator {
    private static let minLength = 2
    private static let maxLength = 24
    private static let allowedPattern = "^[А-Яа-яЁёІіЎўA-Za-z0-9 _-]+$"

    static func validate(
        _ rawName: String,
        containsOffensiveText: (String) -> Bool
    ) -> LeaderboardNicknameError? {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= minLength, trimmed.count <= maxLength else {
            return .tooShortOrLong
        }
        guard trimmed.range(of: allowedPattern, options: .regularExpression) != nil else {
            return .invalidCharacters
        }
        if containsOffensiveText(trimmed) {
            return .offensive
        }
        return nil
    }
}
