// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import SwiftUI

@main
struct AstraNavApp: App {
    @State private var progress: ProgressStore
    @State private var plot = PlotModel()

    static let isUITesting = ProcessInfo.processInfo.arguments.contains("-ui-testing")

    init() {
        if Self.isUITesting, let d = UserDefaults(suiteName: "ui-testing") {
            d.removePersistentDomain(forName: "ui-testing")
            _progress = State(initialValue: ProgressStore(defaults: d))
        } else {
            _progress = State(initialValue: ProgressStore())
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(progress)
                .environment(plot)
                .preferredColorScheme(.dark)
                .tint(Aegean.seafoam)
        }
    }
}
