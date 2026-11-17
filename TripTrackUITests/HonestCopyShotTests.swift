import XCTest

/// Кадры текстов, исправленных в 0.8.9 (docs/releases/0.8.9/honest-copy.md):
/// карточка-пример онбординга и экран геолокации. Ничего не утверждает про
/// разрешения — только снимает, что видит человек. Кадры уходят в результат
/// прогона как вложения.
@MainActor
final class HonestCopyShotTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDownWithError() throws {
        app?.terminate()
        app = nil
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func launch(page: Int, lang: String) {
        app.launchArguments = [
            "-ui-test-onboarding", "-onboardingStartPage", "\(page)",
            "-appLanguage", lang, "-AppleLanguages", "(\(lang))",
        ]
        app.launch()
    }

    func testSampleTripCardRu() {
        launch(page: 1, lang: "ru")
        assertHonestCard(example: "Пример", ownTripPrefix: "Поездка ·")
        capture("onboarding-sample-ru")
    }

    func testSampleTripCardEn() {
        launch(page: 1, lang: "en")
        assertHonestCard(example: "Example", ownTripPrefix: "Trip ·")
        capture("onboarding-sample-en")
    }

    /// Без поездок на карточке пример, и он подписан «Пример»; с поездками —
    /// своя последняя поездка, и подписи нет. Контейнер у тестов общий, и до
    /// этого класса прогон часто уже засеял поездки, поэтому годятся оба кадра.
    private func assertHonestCard(example: String, ownTripPrefix: String) {
        let label = app.staticTexts[example]
        let ownTrip = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH %@", ownTripPrefix)).firstMatch
        XCTAssertTrue(label.waitForExistence(timeout: 5) || ownTrip.exists,
                      "a mock trip must be labelled as an example, not as recorded")
        if ownTrip.exists {
            XCTAssertFalse(label.exists, "a real trip is not an example")
        }
    }

    func testLocationExplanationRu() {
        launch(page: 2, lang: "ru")
        XCTAssertTrue(app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS 'покидают телефон'")).firstMatch.waitForExistence(timeout: 5))
        capture("onboarding-location-ru")
    }

    /// Немецкий перешёл на «Sie» (10 окт 2026) и стал длиннее — кадры
    /// проверяют, что заголовки онбординга помещаются.
    func testGermanFormalOnboarding() {
        for page in 0...4 {
            launch(page: page, lang: "de")
            sleep(2)
            capture("onboarding-de-\(page)")
            app.terminate()
        }
    }
}
