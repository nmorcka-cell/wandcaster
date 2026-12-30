import XCTest

final class TalonUITests: XCTestCase {
    @MainActor
    func testBrowsing() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let address = app.textFields["address"]
        XCTAssertTrue(address.waitForExistence(timeout: 20))
        XCTAssertEqual(address.value as? String, "google.com")

        let shield = app.buttons["Ad Blocker"]
        let ready = expectation(for: NSPredicate(format: "value == 'On'"), evaluatedWith: shield)
        wait(for: [ready], timeout: 240)
        snap("1-start")

        address.tap()
        address.typeText("example.com\n")
        let words = NSPredicate(format: "label CONTAINS 'documentation examples'")
        XCTAssertTrue(app.webViews.staticTexts.matching(words).firstMatch.waitForExistence(timeout: 30))
        XCTAssertEqual(address.value as? String, "example.com")

        shield.tap()
        XCTAssertTrue(app.switches["Block on example.com"].waitForExistence(timeout: 5))
        snap("2-shield")
        app.switches["Block on example.com"].switches.firstMatch.tap()
        expectation(for: NSPredicate(format: "value == 'Off'"), evaluatedWith: shield)
        waitForExpectations(timeout: 10)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()

        app.buttons["New Tab"].tap()
        address.tap()
        address.typeText("kestrel bird\n")
        let searched = expectation(for: NSPredicate(format: "value BEGINSWITH 'google.'"), evaluatedWith: address)
        wait(for: [searched], timeout: 30)
        sleep(6)
        snap("3-search")

        address.tap()
        address.typeText("no-such-site.invalid\n")
        XCTAssertTrue(app.buttons["Try Again"].waitForExistence(timeout: 30))
        snap("4-error")

        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Example Domain"].waitForExistence(timeout: 20) || app.buttons["example.com"].exists)
        snap("5-restored")
    }

    @MainActor
    private func snap(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
