// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import Foundation
import Observation

enum CardState: String { case practice, mastered }

/// Study progress. It stays on this device in UserDefaults and is never sent anywhere.
@MainActor @Observable
final class ProgressStore {
    private let defaults: UserDefaults
    private(set) var cards: [String: CardState]
    private(set) var bestScore: Int
    private(set) var attempts: Int

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let raw = defaults.dictionary(forKey: "cards") as? [String: String] ?? [:]
        cards = raw.compactMapValues(CardState.init)
        bestScore = defaults.integer(forKey: "quizBest")
        attempts = defaults.integer(forKey: "quizAttempts")
    }

    func mark(_ card: FlashCard, _ state: CardState?) {
        cards[card.id] = state
        defaults.set(cards.mapValues(\.rawValue), forKey: "cards")
    }
    func count(_ state: CardState) -> Int { cards.values.filter { $0 == state }.count }

    func record(scorePercent: Int) {
        attempts += 1
        bestScore = max(bestScore, scorePercent)
        defaults.set(attempts, forKey: "quizAttempts")
        defaults.set(bestScore, forKey: "quizBest")
    }
    func resetCards() { cards = [:]; defaults.removeObject(forKey: "cards") }
    func resetQuiz() {
        attempts = 0; bestScore = 0
        defaults.removeObject(forKey: "quizAttempts"); defaults.removeObject(forKey: "quizBest")
    }
}

/// The plotting sheet, shared with the sight reduction calculator.
@MainActor @Observable
final class PlotModel {
    var latitude = 37.0
    var longitude = 24.0
    var lines = [PositionLine(id: 1, azimuth: 120, intercept: 8), PositionLine(id: 2, azimuth: 215, intercept: -5),
                 PositionLine(id: 3, isOn: false, azimuth: 340, intercept: 4)]
    var selected = 0
    var fixOffset: (east: Double, north: Double)? { FixSolver.offset(of: lines) }
    var fix: (latitude: Double, longitude: Double)? {
        fixOffset.map { FixSolver.position(latitude: latitude, longitude: longitude, offset: $0) }
    }
}

/// One run of the practice test.
@MainActor @Observable
final class QuizSession {
    struct Item { let question: QuizQuestion; let order: [Int]; var chosen: Int? }
    private(set) var items: [Item]
    private(set) var index = 0
    private(set) var finished = false

    init(count: Int = 10, shuffled: Bool = true) {
        let pool = shuffled ? QuizQuestion.all.shuffled() : QuizQuestion.all
        items = pool.prefix(count).map { Item(question: $0, order: shuffled ? [0, 1, 2, 3].shuffled() : [0, 1, 2, 3], chosen: nil) }
    }
    var current: Item { items[index] }
    var score: Int { items.filter { $0.chosen == 0 }.count }
    var percent: Int { Int((Double(score) / Double(items.count) * 100).rounded()) }
    /// `option` is the text index, where 0 is right. Only the first answer counts.
    func answer(_ option: Int) { if items[index].chosen == nil { items[index].chosen = option } }
    func next() { if index + 1 < items.count { index += 1 } else { finished = true } }
}
