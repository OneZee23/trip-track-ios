import XCTest

/// Local helper for the 13 Nov 2026 video draft, not for the suite: drives a simulator that holds only
/// the GPX cat trip through the Atlas timelapse and the single-trip reveal while `simctl io recordVideo`
/// films the screen. Needs TEST_RUNNER_TT_DEMO_GPX with an absolute GPX path.
final class VideoDemoCatTests: XCTestCase {
    func testCatReveal() throws {
        guard let gpx = ProcessInfo.processInfo.environment["TT_DEMO_GPX"] else {
            throw XCTSkip("TT_DEMO_GPX is not set")
        }
        let app = XCUIApplication()
        app.launchArguments += [
            "-hasCompletedOnboarding", "<true/>", "-seed-trip-gpx", gpx,
            "-appLanguage", "ru", "-appThemeMode", "light",
            "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"
        ]
        if ProcessInfo.processInfo.environment["TT_DEMO_NIGHT"] == "1" {
            app.launchArguments += ["-atlas.mapAppearance", "<7b2273686f777350686f746f73223a747275652c227374796c65223a226e69676874227d>"]
        }
        app.launch()
        sleep(6)
        app.buttons["tab_maps"].tap()
        XCTAssertTrue(app.buttons["atlas_explored_title"].firstMatch.waitForExistence(timeout: 30))
        sleep(5)
        let play = app.buttons["atlas_timelapse"]
        XCTAssertTrue(play.waitForExistence(timeout: 20))
        play.tap()
        sleep(15)
        app.buttons["atlas_timelapse_close"].tap()
        sleep(2)
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            .press(forDuration: 0.05,
                   thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)))
        let region = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'atlas_region_'")).firstMatch
        XCTAssertTrue(region.waitForExistence(timeout: 20))
        region.tap()
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.58))
            .press(forDuration: 0.05,
                   thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.18)))
        let trip = app.buttons["atlas_region_trip"].firstMatch
        XCTAssertTrue(trip.waitForExistence(timeout: 20))
        trip.tap()
        let actions = app.buttons["detail_actions"].firstMatch
        XCTAssertTrue(actions.waitForExistence(timeout: 20))
        sleep(3)
        actions.tap()
        let reveal = app.buttons["detail_action_reveal"]
        XCTAssertTrue(reveal.waitForExistence(timeout: 10))
        reveal.tap()
        sleep(12)
        // Перемотка пальцем: рисунок проявляется под пальцем слева направо.
        let scrubber = app.descendants(matching: .any)["atlas_timelapse_scrubber"].firstMatch
        if scrubber.waitForExistence(timeout: 6) {
            let frame = scrubber.frame
            let from = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.minX + 20, dy: frame.midY))
            let to = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.maxX - 20, dy: frame.midY))
            from.press(forDuration: 0.3, thenDragTo: to, withVelocity: 110, thenHoldForDuration: 1.0)
        }
        sleep(3)
    }
}
