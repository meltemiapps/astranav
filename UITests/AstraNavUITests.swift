// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import XCTest

@MainActor
final class AstraNavUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws { continueAfterFailure = false; XCUIDevice.shared.orientation = .portrait }
    override func tearDown() async throws { XCUIDevice.shared.orientation = .portrait }

    private func launch(_ lang: String = "en", _ locale: String = "en_GB", tab: String? = nil) {
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-AppleLanguages", "(\(lang))", "-AppleLocale", locale]
        app.launch()
        if let tab { open(tab) }
    }
    private func el(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    private let tabs = ["theory": 0, "cards": 1, "charts": 2, "test": 3, "about": 4]
    private func open(_ tab: String) {
        let bar = app.tabBars.firstMatch
        if bar.waitForExistence(timeout: 5), bar.buttons.count >= 5 { bar.buttons.element(boundBy: tabs[tab]!).tap(); return }
        let item = el("tab.\(tab)")
        XCTAssertTrue(item.waitForExistence(timeout: 5), "no tab \(tab)\n\(app.debugDescription)")
        item.tap()
    }
    /// Scrolls until the element can be tapped.
    @discardableResult private func reveal(_ id: String) -> XCUIElement {
        let e = el(id)
        _ = e.waitForExistence(timeout: 5)
        for _ in 0..<8 where !(e.exists && e.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(e.exists && e.isHittable, "\(id) cannot be reached")
        return e
    }
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }

    func testTheory() {
        launch()
        XCTAssertTrue(el("sphere.canvas").waitForExistence(timeout: 10))
        XCTAssertTrue(el("logo").exists)
        shot("01-sphere")
        let before = el("sphere.hc").label
        reveal("sphere.lat.plus").tap()
        XCTAssertNotEqual(el("sphere.hc").label, before)
        app.swipeDown(); app.swipeDown()
        el("theory.altitude").tap()
        XCTAssertTrue(el("alt.ie.plus").waitForExistence(timeout: 5))
        shot("02-altitude")
        let ho = el("alt.result.Ho").label
        reveal("alt.ie.plus").tap()
        XCTAssertNotEqual(el("alt.result.Ho").label, ho)
        app.swipeDown(); app.swipeDown()
        el("theory.lessons").tap()
        reveal("lesson.noon").tap()
        XCTAssertTrue(el("lesson.detail").waitForExistence(timeout: 5))
        shot("03-lesson")
    }

    func testFlashCards() {
        launch(tab: "cards")
        let card = el("card")
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        XCTAssertEqual(card.label, "Celestial sphere")
        shot("04-card-front")
        card.tap()
        XCTAssertTrue(card.label.hasPrefix("An imaginary sphere"))
        sleep(1); shot("05-card-back")
        reveal("card.mastered").tap()
        XCTAssertTrue(el("cards.masteredCount").label.hasPrefix("1 /"))
        XCTAssertEqual(el("card").label, "Zenith")
        reveal("card.practice").tap()
        app.swipeDown()
        XCTAssertEqual(el("cards.practiceCount").label, "1")
        el("filter.practice").tap()
        XCTAssertEqual(el("card").label, "Zenith")
        reveal("card.mastered").tap()
        XCTAssertTrue(el("cards.empty").waitForExistence(timeout: 5))
        el("filter.time").tap()
        XCTAssertEqual(el("card.position").label, "1 / 6")
        el("cards.shuffle").tap()
        XCTAssertEqual(el("card.position").label, "1 / 6")
        el("cards.reset").tap()
        app.alerts.buttons["Reset"].tap()
        XCTAssertTrue(el("cards.masteredCount").label.hasPrefix("0 /"))
    }

    func testSightGuideAndTrainer() {
        launch(tab: "charts")
        XCTAssertTrue(el("step.label").waitForExistence(timeout: 10))
        shot("06-guide")
        for n in 2...5 { reveal("step.next").tap(); XCTAssertTrue(el("step.label").label.contains("Step \(n) of 5")) }
        reveal("trainer.check").tap()
        XCTAssertTrue(el("trainer.result").label.contains("30.0′ too low"), el("trainer.result").label)
        shot("07-trainer")
        app.swipeDown(); app.swipeDown()
        el("charts.skills").tap()
        XCTAssertTrue(app.staticTexts["Measure distance"].waitForExistence(timeout: 5))
        shot("10-skills")
    }

    func testPlottingAndReduction() {
        launch(tab: "charts")
        XCTAssertTrue(el("charts.plot").waitForExistence(timeout: 10))
        el("charts.plot").tap()
        XCTAssertTrue(el("plot.canvas").waitForExistence(timeout: 5))
        shot("08-plot")
        let fix = el("plot.fix").label
        XCTAssertTrue(fix.contains("N") && fix.contains("E"), fix)
        reveal("plot.azimuth.plus").tap()
        app.swipeDown(); app.swipeDown()
        XCTAssertNotEqual(el("plot.fix").label, fix)
        el("charts.reduce").tap()
        XCTAssertTrue(el("reduce.hc").waitForExistence(timeout: 5))
        shot("09-reduce")
        XCTAssertEqual(el("reduce.hc").label, "66° 28.5′")
        reveal("reduce.send").tap()
        XCTAssertTrue(el("plot.canvas").waitForExistence(timeout: 5))
    }

    func testPracticeTest() {
        launch(tab: "test")
        reveal("quiz.start").tap()
        for n in 1...10 {
            XCTAssertTrue(el("quiz.progress").waitForExistence(timeout: 5))
            app.swipeDown()
            XCTAssertEqual(el("quiz.progress").label, "Question \(n) of 10")
            reveal(n == 2 ? "quiz.option.1" : "quiz.option.0").tap()
            XCTAssertTrue(el("quiz.verdict").waitForExistence(timeout: 5))
            XCTAssertEqual(el("quiz.verdict").label, n == 2 ? "Not quite" : "Correct")
            if n == 1 { shot("11-quiz") }
            reveal("quiz.next").tap()
        }
        XCTAssertTrue(el("quiz.percent").waitForExistence(timeout: 5))
        app.swipeDown(); app.swipeDown()
        XCTAssertEqual(el("quiz.percent").label, "90%")
        shot("12-score")
        reveal("quiz.done").tap()
        app.swipeDown()
        XCTAssertEqual(el("quiz.best").label, "90%")
        reveal("quiz.reset").tap()
        app.alerts.buttons["Reset"].tap()
        XCTAssertEqual(el("quiz.attempts").label, "0")
    }

    func testLandscape() {
        XCUIDevice.shared.orientation = .landscapeLeft
        launch()
        XCTAssertTrue(el("sphere.canvas").waitForExistence(timeout: 10))
        shot("30-landscape-theory")
        open("charts")
        XCTAssertTrue(el("charts.plot").waitForExistence(timeout: 5))
        el("charts.plot").tap()
        XCTAssertTrue(el("plot.canvas").waitForExistence(timeout: 5))
        shot("31-landscape-plot")
        open("about")
        XCTAssertTrue(el("about.version").waitForExistence(timeout: 5))
        shot("32-landscape-about")
    }

    func testAboutAndLicence() {
        launch(tab: "about")
        XCTAssertTrue(el("about.version").waitForExistence(timeout: 10))
        shot("13-about")
        reveal("about.licence").tap()
        XCTAssertTrue(app.navigationBars["GNU GPL v3"].waitForExistence(timeout: 5))
    }

    func testEveryLanguageShowsTranslatedScreens() {
        let expected = [("el", "el_GR", "Ουράνια σφαίρα"), ("it", "it_IT", "Sfera celeste"), ("es", "es_ES", "Esfera celeste"),
                        ("es-MX", "es_MX", "Esfera celeste"), ("zh-Hans", "zh_Hans_SG", "天球"), ("ja", "ja_JP", "天球")]
        for (lang, locale, text) in expected {
            launch(lang, locale)
            XCTAssertTrue(el("theory.sphere").waitForExistence(timeout: 10), lang)
            XCTAssertEqual(el("theory.sphere").label, text, lang)
            el("theory.altitude").tap()
            shot("20-\(lang)-altitude")
            open("charts"); shot("21-\(lang)-charts")
            open("test"); shot("22-\(lang)-test")
            app.terminate()
        }
    }
}
