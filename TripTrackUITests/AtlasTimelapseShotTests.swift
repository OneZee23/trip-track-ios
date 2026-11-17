import XCTest

final class AtlasTimelapseShotTests: XCTestCase {
    func testAtlasAndTripTimelapseShots() {
        let app = XCUIApplication()
        app.launchArguments += [
            "-hasCompletedOnboarding", "<true/>", "-seed-map-demo",
            "-appLanguage", "ru", "-appThemeMode", "light",
            "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"
        ]
        app.launch()
        app.buttons["tab_maps"].tap()
        XCTAssertTrue(app.buttons["atlas_explored_title"].firstMatch.waitForExistence(timeout: 30))

        let atlasButton = app.buttons["atlas_timelapse"]
        XCTAssertTrue(atlasButton.waitForExistence(timeout: 20))
        atlasButton.tap()
        XCTAssertTrue(app.staticTexts["atlas_timelapse_wordmark"].waitForExistence(timeout: 20))
        usleep(1_000_000)
        snap("atlas_timelapse_1s")
        usleep(4_000_000)
        snap("atlas_timelapse_5s")
        usleep(7_500_000)
        snap("atlas_timelapse_end")

        // Кнопки возвращаются через полторы секунды после вспышки: законченный кадр
        // стоит чистым для записи экрана.
        let close = app.buttons["atlas_timelapse_close"]
        XCTAssertTrue(close.waitForExistence(timeout: 6))
        snap("atlas_timelapse_chrome")

        // «Сохранить видео»: полоса с отменой, потом либо лист «Поделиться», либо тост.
        // На симуляторе плиток карты нет, и честный ответ — тост «Карта не загрузилась».
        let export = app.buttons["atlas_timelapse_export"]
        XCTAssertTrue(export.waitForExistence(timeout: 3))
        export.tap()
        let progress = app.descendants(matching: .any)["atlas_timelapse_export_progress"].firstMatch
        XCTAssertTrue(progress.waitForExistence(timeout: 3))
        snap("atlas_timelapse_export_progress")
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: progress)
        waitForExpectations(timeout: 30)
        snap("atlas_timelapse_export_result")
        if !close.isHittable {
            // Лист «Поделиться» поверх экрана — закрываем его, а не экран.
            app.swipeDown()
        }
        XCTAssertTrue(close.waitForExistence(timeout: 6))
        close.tap()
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
        actions.tap()
        let reveal = app.buttons["detail_action_reveal"]
        XCTAssertTrue(reveal.waitForExistence(timeout: 10))
        reveal.tap()
        XCTAssertTrue(app.staticTexts["atlas_timelapse_wordmark"].waitForExistence(timeout: 20))
        usleep(700_000)
        snap("trip_timelapse_start")
        // Кнопки прячутся через секунду проигрывания, и вернуть их обязан тап по самой
        // карте: жест SwiftUI поверх `MKMapView` касаний не получал (13 ноября 2026).
        usleep(1_800_000)
        XCTAssertFalse(app.buttons["atlas_timelapse_close"].exists)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.5)).tap()
        let wholeAtlas = app.buttons["atlas_timelapse_whole_atlas"]
        XCTAssertTrue(wholeAtlas.waitForExistence(timeout: 3))
        wholeAtlas.tap()
        usleep(500_000)
        snap("trip_timelapse_whole_atlas")
        usleep(8_000_000)
        snap("trip_timelapse_end")
    }

    private func snap(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
