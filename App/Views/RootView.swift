// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import SwiftUI

enum AppTab: String, CaseIterable {
    case theory, cards, charts, test, about
    var title: String { L("tab.\(rawValue)") }
    var symbol: String {
        switch self {
        case .theory: "globe"
        case .cards: "rectangle.on.rectangle.angled"
        case .charts: "scope"
        case .test: "checkmark.seal"
        case .about: "info.circle"
        }
    }
}

/// Bottom tab bar on iPhone, sidebar on iPad.
struct RootView: View {
    @State private var tab: AppTab = .theory
    @State private var startsWide: Bool?
    var body: some View {
        // In portrait the iPad sidebar would open on top of the page, so start with the top tab bar there.
        // Decided once at launch: changing it while the device rotates makes SwiftUI update itself mid-layout.
        if let startsWide { tabs(sidebar: startsWide) } else {
            AegeanBackground().onGeometryChange(for: Bool.self) { $0.size.width > $0.size.height } action: { startsWide = $0 }
        }
    }

    private func tabs(sidebar: Bool) -> some View {
        TabView(selection: $tab) {
            ForEach(AppTab.allCases, id: \.self) { t in
                Tab(t.title, systemImage: t.symbol, value: t) {
                    NavigationStack { screen(t) }
                }
                .accessibilityIdentifier("tab.\(t.rawValue)")
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .defaultAdaptableTabBarPlacement(sidebar ? .sidebar : .tabBar)
        .tabViewSidebarHeader {
            HStack(spacing: 12) {
                LogoMark(size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "Αστροναυτιλία").font(.title2.bold())
                    Text(L("app.tagline")).font(.caption).foregroundStyle(Aegean.secondary)
                }
            }
            .padding(.vertical, 8)
        }
    }

    @ViewBuilder private func screen(_ t: AppTab) -> some View {
        switch t {
        case .theory: TheoryView()
        case .cards: CardsView()
        case .charts: ChartsView()
        case .test: QuizView()
        case .about: AboutView()
        }
    }
}
