import XCTest

final class Rewind2026NavigationTests: XCTestCase {
    @MainActor
    func testStoriesPosterAndReplay() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += [
            "-hasCompletedOnboarding", "<true/>", "-seed-map-demo", "-debug-rewind-2026",
            "-appLanguage", "ru", "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU",
        ]
        app.launch()

        func tap(_ id: String) {
            let button = app.buttons[id].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 8), id)
            button.tap()
        }
        func shot(_ name: String) {
            let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            image.lifetime = .keepAlways
            image.name = name
            add(image)
        }

        XCTAssertTrue(app.buttons["rewind_next"].firstMatch.waitForExistence(timeout: 35))
        shot("cover")
        tap("rewind_next")
        tap("rewind_back")
        app.swipeLeft()
        tap("rewind_next")
        XCTAssertTrue(app.buttons["rewind_2026_timelapse_button"].firstMatch.waitForExistence(timeout: 8))
        shot("atlas")
        tap("rewind_2026_timelapse_button")
        let counter = app.descendants(matching: .any)["atlas_timelapse_counter"].firstMatch
        XCTAssertTrue(counter.waitForExistence(timeout: 12))
        shot("video")
        // Controls fade while the movie plays and return when it finishes.
        let closeVideo = app.buttons["atlas_timelapse_close"].firstMatch
        XCTAssertTrue(closeVideo.waitForExistence(timeout: 22))
        closeVideo.tap()
        tap("rewind_open_poster")
        XCTAssertTrue(app.buttons["rewind_include_private"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["rewind_2026_share_button"].firstMatch.exists)
        tap("rewind_include_private")
        XCTAssertTrue(app.buttons["rewind_2026_share_button"].firstMatch.waitForExistence(timeout: 8))
        shot("studio")
        tap("rewind_warmPaper")
        let square = app.buttons["rewind_format_square1x1"].firstMatch
        XCTAssertTrue(square.waitForExistence(timeout: 5))
        square.tap()
        XCTAssertTrue(square.isSelected)
        shot("studio-square")
        tap("rewind_close_poster")

        for _ in 0..<6 {
            if app.buttons["rewind_plans"].firstMatch.exists { break }
            tap("rewind_next")
        }
        tap("rewind_plans")
        shot("plans")
        tap("rewind_close_plans")
        tap("rewind_next")
        XCTAssertTrue(app.buttons["rewind_2026_done_button"].firstMatch.waitForExistence(timeout: 8))
        shot("thanks")
        tap("rewind_open_poster")
        tap("rewind_exclude_private")
        XCTAssertTrue(app.buttons["rewind_save"].firstMatch.waitForExistence(timeout: 8))
        tap("rewind_close_poster")
        tap("rewind_replay")
        XCTAssertTrue(app.buttons["rewind_next"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["rewind_back"].firstMatch.exists)
        tap("rewind_2026_close")
        XCTAssertTrue(app.buttons["rewind_next"].firstMatch.waitForNonExistence(timeout: 5))
    }
}
