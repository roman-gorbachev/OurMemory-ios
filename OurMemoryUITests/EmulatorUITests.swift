import XCTest

@MainActor
final class EmulatorUITests: XCTestCase {
    private static let promptTimeout: TimeInterval = 3
    private static let center = CGVector(dx: 0.5, dy: 0.5)
    private static let timeout: TimeInterval = 15
    private static let cycles = 2
    private static let cards = 20
    private static let maps = 10
    private static let cancellations = 10

    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "com.gorman.ourmemory.emulator")
        app.launchArguments = ["-intro_seen", "YES", "-notifications_asked", "YES", "-app_language", "ru", "-AppleLanguages", "(ru)"]
        app.launch()
        return app
    }

    private func open(_ element: XCUIElement) {
        XCTAssertTrue(element.exists || element.waitForExistence(timeout: Self.timeout))
        if element.isHittable {
            element.tap()
        } else {
            element.coordinate(withNormalizedOffset: Self.center).tap()
        }
    }

    func testStressNavigation() {
        let app = launch()
        let tabs = app.tabBars.buttons
        let back = app.navigationBars.buttons.firstMatch
        for cycle in 0..<Self.cycles {
            for _ in 0..<Self.cards {
                open(app.buttons["Test 1"])
                let candle = app.buttons["Зажечь свечу памяти"]
                XCTAssertTrue(candle.exists || candle.waitForExistence(timeout: Self.timeout))
                open(back)
            }
            for _ in 0..<Self.maps {
                open(tabs["Карта"])
                let tours = app.buttons["Экскурсии"]
                XCTAssertTrue(tours.exists || tours.waitForExistence(timeout: Self.timeout))
                open(tabs["Ветераны"])
            }
            print("Catalog cycle completed", cycle)
        }
    }

    func testSearch() {
        let app = launch()
        let search = app.searchFields.firstMatch
        open(search)
        search.typeText("Test 99")
        XCTAssertTrue(app.buttons["Test 99"].waitForExistence(timeout: Self.timeout))
        XCTAssertFalse(app.buttons["Test 1"].exists)
    }

    func testRequestsAndAdmin() {
        let app = launch()
        open(app.tabBars.buttons["Ещё"])
        open(app.buttons["Мои обращения"])
        open(app.navigationBars.buttons.firstMatch)
        app.swipeUp()
        app.swipeUp()
        open(app.buttons["Вход для администратора"])
        let email = app.textFields.firstMatch
        open(email)
        email.typeText("admin@example.test")
        let password = app.secureTextFields.firstMatch
        open(password)
        let credential = "6598321476"
        for character in credential {
            password.typeText(String(character))
        }
        password.typeText("\n")
        let admin = app.tabBars.buttons["Админ"]
        XCTAssertTrue(admin.waitForExistence(timeout: Self.timeout))
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for host in [app, system] {
            let dismiss = host.buttons.matching(NSPredicate(format: "label IN %@", ["Not Now", "Не сейчас"])).firstMatch
            if dismiss.waitForExistence(timeout: Self.promptTimeout) {
                dismiss.tap()
                break
            }
        }
        if !admin.isSelected { open(admin) }
        let back = app.navigationBars.buttons.firstMatch
        for (area, add) in [("Ветераны", "Добавить ветерана"), ("Места захоронения", "Добавить место"), ("Экскурсии", "Добавить экскурсию")] {
            let row = app.collectionViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", area)).firstMatch
            open(row)
            for _ in 0..<Self.cancellations {
                open(app.buttons[add])
                let save = app.buttons["Сохранить"]
                XCTAssertTrue(save.exists || save.waitForExistence(timeout: Self.timeout))
                open(back)
            }
            open(back)
        }
        open(app.buttons["Выйти"])
        XCTAssertTrue(app.tabBars.buttons["Админ"].waitForNonExistence(timeout: Self.timeout))
    }
}
