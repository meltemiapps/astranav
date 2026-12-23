// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import SwiftUI

struct AboutView: View {
    @Environment(\.openURL) private var openURL
    private var version: String {
        let i = Bundle.main.infoDictionary
        return "\(i?["CFBundleShortVersionString"] as? String ?? "") (\(i?["CFBundleVersion"] as? String ?? ""))"
    }
    var body: some View {
        Page(title: L("tab.about")) {
            TwoPane {
                VStack(spacing: 12) {
                    LogoMark(size: 140).shadow(color: .black.opacity(0.4), radius: 16, y: 8)
                    Text(verbatim: "Αστροναυτιλία").font(.largeTitle.bold()).foregroundStyle(Aegean.foam)
                    Text(L("app.tagline")).foregroundStyle(Aegean.secondary)
                    Text(L("about.version", version)).font(.footnote).foregroundStyle(Aegean.secondary).accessibilityIdentifier("about.version")
                    Text(verbatim: "© 2026 Meltemi Apps Ltd").font(.footnote).foregroundStyle(Aegean.secondary)
                }
                .frame(maxWidth: .infinity).glassCard()
                block("about.safety", "exclamationmark.triangle")
            } second: {
                block("about.privacy", "lock.shield")
                VStack(alignment: .leading, spacing: 10) {
                    block("about.licence", "doc.text", card: false)
                    NavigationLink { LicenceView() } label: { Label(L("about.licence.read"), systemImage: "chevron.right").frame(minHeight: 44) }
                        .accessibilityIdentifier("about.licence")
                }
                .glassCard()
                VStack(alignment: .leading, spacing: 10) {
                    block("about.language", "character.bubble", card: false)
                    Button { if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) } } label: {
                        Label(L("about.language.open"), systemImage: "gear").frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("about.settings")
                }
                .glassCard()
            }
        }
    }
    @ViewBuilder private func block(_ key: String, _ symbol: String, card: Bool = true) -> some View {
        let v = VStack(alignment: .leading, spacing: 8) {
            Label { SectionTitle(L("\(key).title")) } icon: { Image(systemName: symbol).foregroundStyle(Aegean.gold) }
            Text(L("\(key).body")).lineSpacing(3).foregroundStyle(Aegean.foam).fixedSize(horizontal: false, vertical: true)
        }
        if card { v.glassCard() } else { v }
    }
}

struct LicenceView: View {
    private let lines: [String] = {
        guard let u = Bundle.main.url(forResource: "LICENSE", withExtension: "txt"), let t = try? String(contentsOf: u, encoding: .utf8) else { return [] }
        return t.components(separatedBy: "\n\n")
    }()
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(Array(lines.enumerated()), id: \.offset) { Text(verbatim: $0.element).font(.footnote.monospaced()).foregroundStyle(Aegean.foam) }
            }
            .padding(18).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(AegeanBackground())
        .navigationTitle(Text(verbatim: "GNU GPL v3"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
