// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import XCTest
@testable import AstraNav

@MainActor
final class ContentTests: XCTestCase {
    private let languages = ["en", "el", "it", "es", "es-MX", "zh-Hans", "ja"]

    func testEveryTextExistsInEveryLanguage() throws {
        var keys = AppTab.allCases.map { "tab.\($0.rawValue)" } + Topic.allCases.map { "topic.\($0.rawValue)" } + SightBody.allCases.map { "body.\($0.rawValue)" }
        keys += FlashCard.all.flatMap { ["card.\($0.id).term", "card.\($0.id).def"] }
        keys += QuizQuestion.all.flatMap { q in ["q", "o0", "o1", "o2", "o3", "e"].map { "quiz.\(q.id).\($0)" } }
        keys += Lesson.all.flatMap { l in ["title", "summary", "p1", "p2", "p3"].map { "lesson.\(l.id).\($0)" } }
        keys += GuideContent.steps.flatMap { ["guide.\($0).title", "guide.\($0).body", "guide.\($0).tip"] }
        keys += GuideContent.chartSkills.flatMap { ["skill.\($0.0).title", "skill.\($0.0).body"] }
        for lang in languages {
            let path = try XCTUnwrap(Bundle.main.path(forResource: lang, ofType: "lproj"), "no \(lang)")
            let bundle = try XCTUnwrap(Bundle(path: path))
            for k in keys { XCTAssertNotEqual(bundle.localizedString(forKey: k, value: "?", table: nil), "?", "\(lang) \(k)") }
        }
    }
    func testIdsAreUnique() {
        XCTAssertEqual(Set(FlashCard.all.map(\.id)).count, FlashCard.all.count)
        XCTAssertEqual(QuizQuestion.all.count, 24)
        for t in Topic.allCases { XCTAssertTrue(FlashCard.all.contains { $0.topic == t }); XCTAssertTrue(QuizQuestion.all.contains { $0.topic == t }) }
    }
    func testQuizScoringCountsOnlyTheFirstAnswer() {
        let s = QuizSession(count: 4, shuffled: true)
        s.answer(0); s.answer(1); s.next()
        s.answer(2); s.answer(0); s.next()
        s.answer(0); s.next(); s.answer(3)
        XCTAssertFalse(s.finished); s.next()
        XCTAssertTrue(s.finished); XCTAssertEqual(s.score, 2); XCTAssertEqual(s.percent, 50)
    }
    func testShuffledOptionsKeepAllFour() {
        for i in QuizSession(count: 24).items { XCTAssertEqual(i.order.sorted(), [0, 1, 2, 3]) }
    }
    func testProgressIsSavedAndReset() throws {
        let d = try XCTUnwrap(UserDefaults(suiteName: "unit")); d.removePersistentDomain(forName: "unit")
        let a = ProgressStore(defaults: d)
        a.mark(FlashCard.all[0], .mastered); a.mark(FlashCard.all[1], .practice); a.record(scorePercent: 80); a.record(scorePercent: 60)
        let b = ProgressStore(defaults: d)
        XCTAssertEqual(b.count(.mastered), 1); XCTAssertEqual(b.count(.practice), 1); XCTAssertEqual(b.bestScore, 80); XCTAssertEqual(b.attempts, 2)
        b.resetCards(); b.resetQuiz()
        let c = ProgressStore(defaults: d)
        XCTAssertTrue(c.cards.isEmpty); XCTAssertEqual(c.bestScore, 0); XCTAssertEqual(c.attempts, 0)
    }
    func testPrivacyManifestDeclaresNothingCollected() throws {
        let u = try XCTUnwrap(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let p = try XCTUnwrap(try PropertyListSerialization.propertyList(from: Data(contentsOf: u), format: nil) as? [String: Any])
        XCTAssertEqual(p["NSPrivacyTracking"] as? Bool, false)
        XCTAssertEqual((p["NSPrivacyCollectedDataTypes"] as? [Any])?.count, 0)
        XCTAssertEqual((p["NSPrivacyTrackingDomains"] as? [Any])?.count, 0)
    }
    func testLicenceAndLogoAreBundled() throws {
        let u = try XCTUnwrap(Bundle.main.url(forResource: "LICENSE", withExtension: "txt"))
        XCTAssertTrue(try String(contentsOf: u, encoding: .utf8).contains("GNU GENERAL PUBLIC LICENSE"))
        XCTAssertNotNil(UIImage(named: "Logo"))
    }
}
