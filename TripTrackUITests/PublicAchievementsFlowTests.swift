import XCTest

/// Somebody else's whole collection opens from their profile (0.9.1, owner
/// 22 Oct 2026: «хочу посмотреть список всех ачивок другого юзера»).
///
/// Offline fixture: the profile's `recentBadges` holds five ids and
/// `/users/:id/badges` ten, one of them an earned secret. «Достижения» in the
/// profile's sections row opens the «Достижения» screen with the owner's name
/// under the title, and that screen counts the ten, not the preview.
final class PublicAchievementsFlowTests: XCTestCase {
    func testTheCardOpensTheWholeCollection() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "<true/>", "-debug-foreign-trip",
                                "-debug-foreign-profile", "pro", "-appLanguage", "ru", "-appThemeMode", "light"]
        app.launch()

        let preview = app.staticTexts["Foreign trip preview"].firstMatch
        XCTAssertTrue(preview.waitForExistence(timeout: 25))
        preview.tap()
        let pill = app.buttons["detail_author_pill"].firstMatch
        XCTAssertTrue(pill.waitForExistence(timeout: 10))
        pill.tap()
        XCTAssertTrue(app.staticTexts["profile_display_name"].firstMatch.waitForExistence(timeout: 10))

        // С 0.9.1 разделы чужого профиля — одной строкой, карточки достижений
        // на нём нет: вход — «Достижения» в этой строке, а счёт «10 из» живёт
        // на самом экране.
        let all = app.buttons["profile_achievements_entry"].firstMatch
        for _ in 0..<8 where !(all.exists && all.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(all.waitForExistence(timeout: 5), "The profile links to the whole collection")
        attach(app, "public_achievements_card")

        all.tap()
        let screen = app.descendants(matching: .any)["achievements_screen"].firstMatch
        XCTAssertTrue(screen.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Test Traveller"].firstMatch.exists, "The subtitle names whose collection it is")
        let opened = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "10 из ")).firstMatch
        XCTAssertTrue(opened.waitForExistence(timeout: 5), "The hero counts the same ten")
        attach(app, "public_achievements_screen")
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
