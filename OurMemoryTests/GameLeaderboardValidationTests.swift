import XCTest
@testable import OurMemory

final class GameLeaderboardValidationTests: XCTestCase {
    private func containsOffensive(_ text: String) -> Bool {
        return text.lowercased().contains("badword")
    }

    func testAcceptsRussianBelarusianAndLatinNicknames() {
        XCTAssertNil(LeaderboardNicknameValidator.validate("Мінск_1945", containsOffensiveText: containsOffensive))
        XCTAssertNil(LeaderboardNicknameValidator.validate("Іван-Следопыт", containsOffensiveText: containsOffensive))
        XCTAssertNil(LeaderboardNicknameValidator.validate("Ўладзімір 45", containsOffensiveText: containsOffensive))
        XCTAssertNil(LeaderboardNicknameValidator.validate("MemoryKeeper", containsOffensiveText: containsOffensive))
    }

    func testRejectsInvalidLengthCharactersAndProfanity() {
        XCTAssertEqual(
            LeaderboardNicknameValidator.validate("A", containsOffensiveText: containsOffensive),
            .tooShortOrLong
        )
        XCTAssertEqual(
            LeaderboardNicknameValidator.validate(String(repeating: "A", count: 25), containsOffensiveText: containsOffensive),
            .tooShortOrLong
        )
        XCTAssertEqual(
            LeaderboardNicknameValidator.validate("Hero@123!", containsOffensiveText: containsOffensive),
            .invalidCharacters
        )
        XCTAssertEqual(
            LeaderboardNicknameValidator.validate("Player badword", containsOffensiveText: containsOffensive),
            .offensive
        )
    }
}
