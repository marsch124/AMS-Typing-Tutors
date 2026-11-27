import XCTest

/// One screen test for 0.1 (his lean-tests rule): open lesson 4 from Learn, type its first letters, see the live tiles,
/// start again with Esc, and go back to the course. Runs on invented values; nothing is saved.
final class TypingTutorsUITests: XCTestCase {
    func testLessonTakesTheKeysAndShowsLiveNumbers() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest"]
        app.launch()
        app.buttons["side-learn"].click()
        XCTAssertTrue(app.buttons["lesson-4"].waitForExistence(timeout: 5))
        app.buttons["lesson-4"].click()
        let text = app.descendants(matching: .any)["typingText"]
        XCTAssertTrue(text.waitForExistence(timeout: 5))
        let upcoming = text.label
        XCTAssertFalse(upcoming.isEmpty, "the text to type is read out")
        app.typeText(String(upcoming.prefix(8)))
        XCTAssertTrue(app.descendants(matching: .any)["liveSpeed"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["liveAccuracy"].exists)
        let after = text.label
        XCTAssertNotEqual(after, upcoming, "typing moves the cursor on")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertEqual(text.label, upcoming, "Esc starts the same text again")
        app.buttons["backButton"].click()
        XCTAssertTrue(app.descendants(matching: .any)["learnPage"].waitForExistence(timeout: 5))
    }
}
