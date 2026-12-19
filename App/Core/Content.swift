// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import Foundation

/// Looks up a text from the string catalog.
func L(_ key: String) -> String { Bundle.main.localizedString(forKey: key, value: nil, table: nil) }
func L(_ key: String, _ args: CVarArg...) -> String { String(format: L(key), locale: .current, arguments: args) }

enum Topic: String, CaseIterable, Identifiable {
    case sphere, time, sextant, corrections, charts
    var id: String { rawValue }
    var title: String { L("topic.\(rawValue)") }
    var symbol: String {
        switch self {
        case .sphere: "globe"
        case .time: "clock"
        case .sextant: "scope"
        case .corrections: "plusminus"
        case .charts: "map"
        }
    }
}

struct FlashCard: Identifiable, Hashable {
    let id: String
    let topic: Topic
    var term: String { L("card.\(id).term") }
    var definition: String { L("card.\(id).def") }

    static let all: [FlashCard] = {
        let ids: [(Topic, [String])] = [
            (.sphere, ["celestialSphere", "zenith", "gp", "declination", "celestialEquator", "ecliptic", "aries", "sha", "polaris"]),
            (.time, ["gha", "lha", "utc", "equationOfTime", "meridianPassage", "chronometer"]),
            (.sextant, ["indexMirror", "horizonMirror", "indexError", "perpendicularity", "sideError", "rocking", "shades"]),
            (.corrections, ["hs", "ha", "ho", "dip", "refraction", "semiDiameter", "parallax"]),
            (.charts, ["assumedPosition", "hc", "intercept", "azimuth", "lop", "runningFix", "plottingSheet", "nauticalMile"]),
        ]
        return ids.flatMap { topic, names in names.map { FlashCard(id: $0, topic: topic) } }
    }()
}

/// Option 0 is always the right answer in the texts; the order is shuffled when a test starts.
struct QuizQuestion: Identifiable, Hashable {
    let id: Int
    let topic: Topic
    var prompt: String { L("quiz.\(id).q") }
    func option(_ i: Int) -> String { L("quiz.\(id).o\(i)") }
    var explanation: String { L("quiz.\(id).e") }

    static let all: [QuizQuestion] = {
        let topics: [Topic] = [.sphere, .sphere, .sphere, .sphere, .time, .time, .time, .time, .time,
                               .sextant, .sextant, .sextant, .sextant, .corrections, .corrections, .corrections, .corrections, .corrections,
                               .charts, .charts, .charts, .charts, .charts, .charts]
        return topics.enumerated().map { QuizQuestion(id: $0.offset + 1, topic: $0.element) }
    }()
}

struct Lesson: Identifiable, Hashable {
    let id: String
    let symbol: String
    var title: String { L("lesson.\(id).title") }
    var summary: String { L("lesson.\(id).summary") }
    var paragraphs: [String] { (1...3).map { L("lesson.\(id).p\($0)") } }

    static let all = [
        Lesson(id: "sphere", symbol: "globe"), Lesson(id: "time", symbol: "clock"),
        Lesson(id: "altitude", symbol: "plusminus"), Lesson(id: "intercept", symbol: "arrow.left.and.right"),
        Lesson(id: "noon", symbol: "sun.max"), Lesson(id: "longitude", symbol: "clock.arrow.circlepath"),
        Lesson(id: "polaris", symbol: "star"),
    ]
}

enum GuideContent {
    static let steps = 1...5
    static let stepSymbols = ["wrench.and.screwdriver", "eye", "sun.horizon", "stopwatch", "pencil.and.list.clipboard"]
    static let chartSkills = [("distance", "ruler"), ("rose", "safari"), ("sheet", "grid"), ("plot", "pencil.line"), ("transfer", "arrow.right.to.line")]
}
