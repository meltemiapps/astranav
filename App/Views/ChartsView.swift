// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import SwiftUI

struct ChartsView: View {
    enum Section: String, CaseIterable {
        case sight, plot, reduce, skills
        var symbol: String { switch self { case .sight: "scope"; case .plot: "grid"; case .reduce: "function"; case .skills: "map" } }
    }
    @State private var section: Section = .sight
    var body: some View {
        Page(title: L("tab.charts")) {
            ChipBar(items: Section.allCases.map { .init(value: $0, title: L("charts.\($0.rawValue)"), symbol: $0.symbol, id: "charts.\($0.rawValue)") },
                    selection: $section)
            switch section {
            case .sight: SightSection()
            case .plot: PlotSection()
            case .reduce: ReductionSection { section = .plot }
            case .skills: ChartSkillsSection()
            }
        }
    }
}

// MARK: Taking a sight

struct SightSection: View {
    @State private var step = 1
    var body: some View {
        TwoPane {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    ForEach(GuideContent.steps, id: \.self) { n in
                        Button { withAnimation(.snappy) { step = n } } label: {
                            ZStack {
                                Circle().fill(n == step ? Aegean.gold : n < step ? Aegean.teal.opacity(0.7) : .white.opacity(0.1))
                                Circle().strokeBorder(.white.opacity(0.4), lineWidth: 1)
                                Text(verbatim: "\(n)").font(.headline).foregroundStyle(n <= step ? Aegean.navy : Aegean.foam)
                            }
                            .frame(width: 44, height: 44).contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L("guide.step", n, 5)).accessibilityIdentifier("step.\(n)")
                        .accessibilityAddTraits(n == step ? .isSelected : [])
                        if n < 5 { Rectangle().fill(.white.opacity(0.25)).frame(height: 1) }
                    }
                }
                Label(L("guide.step", step, 5), systemImage: GuideContent.stepSymbols[step - 1]).font(.subheadline.weight(.semibold)).foregroundStyle(Aegean.gold)
                    .accessibilityIdentifier("step.label")
                SectionTitle(L("guide.\(step).title"))
                Text(L("guide.\(step).body")).lineSpacing(4).foregroundStyle(Aegean.foam)
                Label { Text(L("guide.\(step).tip")) } icon: { Image(systemName: "lightbulb").foregroundStyle(Aegean.gold) }
                    .font(.subheadline).foregroundStyle(Aegean.secondary)
                HStack(spacing: 12) {
                    PrimaryButton(title: L("guide.back"), tint: Aegean.seafoam, id: "step.back") { withAnimation(.snappy) { step = max(1, step - 1) } }
                        .opacity(step == 1 ? 0.6 : 1).disabled(step == 1)
                    PrimaryButton(title: L(step == 5 ? "guide.restart" : "guide.next"), id: "step.next") { withAnimation(.snappy) { step = step == 5 ? 1 : step + 1 } }
                }
            }
            .glassCard()
        } second: {
            SextantTrainer()
        }
    }
}

/// Bring the Sun down to the horizon and read the sextant.
struct SextantTrainer: View {
    @State private var target = Self.newTarget()
    @State private var reading = 40.0
    @State private var checked = false
    private static func newTarget() -> Double { AstraNavApp.isUITesting ? 40.5 : (Double.random(in: 38.8...41.2) * 600).rounded() / 600 }
    private var errorMinutes: Double { (reading - target) * 60 }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(L("trainer.title"))
            Text(L("trainer.body")).font(.subheadline).foregroundStyle(Aegean.secondary)
            Canvas { ctx, size in
                let c = CGPoint(x: size.width / 2, y: size.height / 2), r = min(size.width, size.height) / 2 - 2
                let lens = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
                ctx.clip(to: lens)
                let horizon = c.y + r * 0.35, scale = r / 90        // 90 arcminutes from centre to edge
                ctx.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: horizon)),
                         with: .linearGradient(Gradient(colors: [Aegean.cobalt, Aegean.seafoam.opacity(0.75)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: horizon)))
                ctx.fill(Path(CGRect(x: 0, y: horizon, width: size.width, height: size.height)),
                         with: .linearGradient(Gradient(colors: [Aegean.pelagic, Aegean.navy]), startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: size.height)))
                let sunR = 16 * scale
                let y = horizon - (target - reading) * 60 * scale - sunR      // lower limb sits target − reading above the horizon
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - sunR * 1.7, y: y - sunR * 1.7, width: sunR * 3.4, height: sunR * 3.4)), with: .color(Aegean.gold.opacity(0.25)))
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - sunR, y: y - sunR, width: 2 * sunR, height: 2 * sunR)), with: .color(Aegean.gold))
                var line = Path(); line.move(to: CGPoint(x: 0, y: horizon)); line.addLine(to: CGPoint(x: size.width, y: horizon))
                ctx.stroke(line, with: .color(.white.opacity(0.8)), lineWidth: 1)
            }
            .frame(height: 250)
            .overlay { Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.9), Aegean.gold, .white.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 4).frame(height: 250) }
            .accessibilityElement().accessibilityLabel(L("trainer.title"))
            ValueRow(title: L("trainer.reading"), value: NavFormat.angle(reading), number: $reading, range: 38...42, step: 1.0 / 60, fine: 0.2 / 60, id: "trainer.reading")
                .onChange(of: reading) { checked = false }
            if checked {
                let good = abs(errorMinutes) <= 1.05
                Label(L(good ? "trainer.good" : errorMinutes > 0 ? "trainer.high" : "trainer.low", NavFormat.number(abs(errorMinutes))),
                      systemImage: good ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundStyle(good ? Aegean.teal : Aegean.gold).accessibilityIdentifier("trainer.result")
            }
            HStack(spacing: 12) {
                PrimaryButton(title: L("trainer.new"), tint: Aegean.seafoam, id: "trainer.new") { target = Self.newTarget(); checked = false }
                PrimaryButton(title: L("trainer.check"), id: "trainer.check") { checked = true }
            }
        }
        .glassCard()
    }
}

// MARK: Plotting sheet

struct PlotSection: View {
    @Environment(PlotModel.self) private var plot
    @State private var radius = 30.0
    static let colors = [Aegean.gold, Aegean.seafoam, Aegean.coral]

    var body: some View {
        @Bindable var plot = plot
        TwoPane {
            VStack(spacing: 12) {
                PlotCanvas(latitude: plot.latitude, longitude: plot.longitude, lines: plot.lines, fix: plot.fixOffset, radiusNM: radius)
                    .aspectRatio(1, contentMode: .fit).frame(maxWidth: 560)
                    .accessibilityElement().accessibilityLabel(L("plot.title")).accessibilityIdentifier("plot.canvas")
                Picker(L("plot.scale"), selection: $radius) {
                    ForEach([15.0, 30, 60], id: \.self) { Text(L("unit.nm", NavFormat.number($0, digits: 0))).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            .frame(maxWidth: .infinity).glassCard()
        } second: {
            VStack(alignment: .leading, spacing: 4) {
                Text(L("plot.fix")).font(.caption).foregroundStyle(Aegean.secondary)
                Text(plot.fix.map { NavFormat.latitude($0.latitude) + "  " + NavFormat.longitude($0.longitude) } ?? L("plot.nofix"))
                    .font(.title3.bold().monospacedDigit()).foregroundStyle(Aegean.gold).accessibilityIdentifier("plot.fix")
            }
            .glassCard(tint: Aegean.teal)
            VStack(alignment: .leading, spacing: 14) {
                SectionTitle(L("plot.lines"))
                ChipBar(items: plot.lines.indices.map { .init(value: $0, title: L("plot.line", $0 + 1), symbol: plot.lines[$0].isOn ? "line.diagonal" : "eye.slash", id: "plot.line\($0 + 1)") },
                        selection: $plot.selected)
                let i = plot.selected
                Toggle(L("plot.show"), isOn: $plot.lines[i].isOn).tint(Aegean.teal).foregroundStyle(Aegean.foam).accessibilityIdentifier("plot.show")
                ValueRow(title: L("plot.azimuth"), value: NavFormat.bearing(plot.lines[i].azimuth), number: $plot.lines[i].azimuth, range: 0...359, step: 1, id: "plot.azimuth")
                ValueRow(title: L("plot.intercept"), value: InterceptText.text(plot.lines[i].intercept), number: $plot.lines[i].intercept, range: -30...30, step: 0.5, fine: 0.1, id: "plot.intercept")
            }
            .glassCard()
            VStack(alignment: .leading, spacing: 14) {
                SectionTitle(L("plot.ap"))
                ValueRow(title: L("field.latitude"), value: NavFormat.latitude(plot.latitude), number: $plot.latitude, range: -70...70, step: 1, id: "plot.lat")
                ValueRow(title: L("field.longitude"), value: NavFormat.longitude(plot.longitude), number: $plot.longitude, range: -180...180, step: 1, fine: 0.1, id: "plot.lon")
                Text(L("plot.note")).font(.footnote).foregroundStyle(Aegean.secondary)
            }
            .glassCard()
        }
    }
}

enum InterceptText {
    static func text(_ nm: Double) -> String {
        let v = (nm * 10).rounded() / 10
        if v == 0 { return L("unit.nm", "0") }
        return L(v > 0 ? "plot.toward" : "plot.away", NavFormat.number(abs(v)))
    }
}

/// Universal plotting sheet centred on the assumed position. The circle radius is `radiusNM`.
struct PlotCanvas: View {
    let latitude, longitude: Double
    let lines: [PositionLine]
    let fix: (east: Double, north: Double)?
    let radiusNM: Double

    var body: some View {
        Canvas { ctx, size in
            let side = min(size.width, size.height), c = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = side * 0.42, s = r / radiusNM
            func pt(_ e: Double, _ n: Double) -> CGPoint { CGPoint(x: c.x + e * s, y: c.y - n * s) }
            func seg(_ a: CGPoint, _ b: CGPoint) -> Path { var p = Path(); p.move(to: a); p.addLine(to: b); return p }
            let half = side / 2 / s
            let sheet = Path(roundedRect: CGRect(x: c.x - side / 2, y: c.y - side / 2, width: side, height: side), cornerRadius: 14)
            ctx.fill(sheet, with: .color(Aegean.navy.opacity(0.55)))
            ctx.stroke(sheet, with: .color(.white.opacity(0.3)), lineWidth: 1)

            // Parallels and meridians every few minutes; meridians close up with the cosine of the latitude.
            let stepMin: Double = radiusNM <= 15 ? 5 : radiusNM <= 30 ? 10 : 20
            let cosLat = NavMath.cosd(latitude)
            var m = (((latitude * 60 - half) / stepMin).rounded(.up)) * stepMin
            while m <= latitude * 60 + half {
                let n = m - latitude * 60
                ctx.stroke(seg(pt(-half, n), pt(half, n)), with: .color(Aegean.seafoam.opacity(0.22)), lineWidth: 1)
                ctx.draw(Text(Self.tick(m)).font(.system(size: 9).monospacedDigit()).foregroundStyle(Aegean.secondary), at: CGPoint(x: c.x - side / 2 + 6, y: pt(0, n).y - 7), anchor: .leading)
                m += stepMin
            }
            let halfLon = half / cosLat
            m = (((longitude * 60 - halfLon) / stepMin).rounded(.up)) * stepMin
            while m <= longitude * 60 + halfLon {
                let e = (m - longitude * 60) * cosLat
                ctx.stroke(seg(pt(e, -half), pt(e, half)), with: .color(Aegean.seafoam.opacity(0.22)), lineWidth: 1)
                if abs(e) < half * 0.86 {
                    ctx.draw(Text(Self.tick(m)).font(.system(size: 9).monospacedDigit()).foregroundStyle(Aegean.secondary), at: CGPoint(x: pt(e, 0).x, y: c.y + side / 2 - 8))
                }
                m += stepMin
            }
            // Compass rose
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(0.55)), lineWidth: 1)
            for d in stride(from: 0, to: 360, by: 5) {
                let len: CGFloat = d % 30 == 0 ? 10 : d % 10 == 0 ? 7 : 4
                let a = Double(d), ux = NavMath.sind(a), uy = -NavMath.cosd(a)
                ctx.stroke(seg(CGPoint(x: c.x + ux * r, y: c.y + uy * r), CGPoint(x: c.x + ux * (r - len), y: c.y + uy * (r - len))), with: .color(.white.opacity(0.5)), lineWidth: 1)
                if d % 30 == 0 {
                    ctx.draw(Text(verbatim: String(format: "%03d", d)).font(.system(size: 10, weight: .semibold).monospacedDigit()).foregroundStyle(Aegean.foam), at: CGPoint(x: c.x + ux * (r - 20), y: c.y + uy * (r - 20)))
                }
            }
            ctx.clip(to: sheet)
            for (i, l) in lines.enumerated() where l.isOn {
                let color = PlotSection.colors[i % 3]
                let ux = NavMath.sind(l.azimuth), un = NavMath.cosd(l.azimuth)
                let foot = pt(ux * l.intercept, un * l.intercept)
                let end = pt(ux * radiusNM * 0.78, un * radiusNM * 0.78)
                ctx.stroke(seg(c, end), with: .color(color.opacity(0.7)), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                let tip = atan2(end.y - c.y, end.x - c.x)
                for da in [2.65, -2.65] { ctx.stroke(seg(end, CGPoint(x: end.x + cos(tip + da) * 9, y: end.y + sin(tip + da) * 9)), with: .color(color.opacity(0.8)), lineWidth: 1.5) }
                ctx.stroke(seg(c, foot), with: .color(color), lineWidth: 2)
                let reach = radiusNM * 2
                ctx.stroke(seg(pt(ux * l.intercept - un * reach, un * l.intercept + ux * reach), pt(ux * l.intercept + un * reach, un * l.intercept - ux * reach)), with: .color(color), lineWidth: 2.5)
                ctx.draw(Text(verbatim: "\(i + 1)").font(.caption.bold()).foregroundStyle(color), at: CGPoint(x: end.x + ux * 10, y: end.y - un * 10))
            }
            ctx.stroke(seg(CGPoint(x: c.x - 6, y: c.y), CGPoint(x: c.x + 6, y: c.y)), with: .color(.white), lineWidth: 2)
            ctx.stroke(seg(CGPoint(x: c.x, y: c.y - 6), CGPoint(x: c.x, y: c.y + 6)), with: .color(.white), lineWidth: 2)
            ctx.draw(Text(verbatim: "AP").font(.caption2.bold()).foregroundStyle(.white), at: CGPoint(x: c.x + 14, y: c.y + 12))
            if let fix {
                let f = pt(fix.east, fix.north)
                ctx.fill(Path(ellipseIn: CGRect(x: f.x - 3, y: f.y - 3, width: 6, height: 6)), with: .color(.white))
                ctx.stroke(Path(ellipseIn: CGRect(x: f.x - 9, y: f.y - 9, width: 18, height: 18)), with: .color(.white), lineWidth: 2)
            }
        }
    }
    static func tick(_ totalMinutes: Double) -> String {
        let t = Int(abs(totalMinutes).rounded())
        return String(format: "%d°%02d′", t / 60, t % 60)
    }
}

// MARK: Sight reduction

struct ReductionSection: View {
    @Environment(PlotModel.self) private var plot
    let showPlot: () -> Void
    @State private var gha = 342.5
    @State private var dec = 14.2
    @State private var ho = 66.6

    var body: some View {
        let lha = NavMath.lha(gha: gha, longitude: plot.longitude)
        let r = NavMath.reduce(latitude: plot.latitude, declination: dec, lha: lha)
        let intercept = (ho - r.hc) * 60
        @Bindable var plot = plot
        TwoPane {
            VStack(alignment: .leading, spacing: 14) {
                SectionTitle(L("reduce.inputs"))
                ValueRow(title: L("field.gha"), value: NavFormat.angle(gha), number: $gha, range: 0...359.9, step: 0.1, fine: 0.1 / 60, id: "reduce.gha")
                ValueRow(title: L("field.declination"), value: NavFormat.latitude(dec), number: $dec, range: -80...80, step: 0.1, fine: 0.1 / 60, id: "reduce.dec")
                ValueRow(title: L("field.ho"), value: NavFormat.angle(ho), number: $ho, range: 5...89, step: 0.1, fine: 0.1 / 60, id: "reduce.ho")
                ValueRow(title: L("reduce.aplat"), value: NavFormat.latitude(plot.latitude), number: $plot.latitude, range: -70...70, step: 1, id: "reduce.lat")
                ValueRow(title: L("reduce.aplon"), value: NavFormat.longitude(plot.longitude), number: $plot.longitude, range: -180...180, step: 1, fine: 0.1 / 60, id: "reduce.lon")
            }
            .glassCard()
        } second: {
            VStack(alignment: .leading, spacing: 14) {
                SectionTitle(L("reduce.result"))
                HStack(alignment: .top) {
                    Readout(title: "LHA", value: NavFormat.angle(lha), id: "reduce.lha")
                    Readout(title: L("sphere.hc"), value: NavFormat.angle(r.hc), id: "reduce.hc")
                }
                HStack(alignment: .top) {
                    Readout(title: L("sphere.zn"), value: NavFormat.bearing(r.zn), tint: Aegean.gold, id: "reduce.zn")
                    Readout(title: L("plot.intercept"), value: InterceptText.text(intercept), tint: Aegean.gold, id: "reduce.intercept")
                }
                if abs(intercept) > 30 {
                    Label(L("reduce.large"), systemImage: "exclamationmark.triangle").font(.subheadline).foregroundStyle(Aegean.gold).accessibilityIdentifier("reduce.large")
                } else {
                    PrimaryButton(title: L("reduce.send", plot.selected + 1), symbol: "grid", id: "reduce.send") {
                        plot.lines[plot.selected].azimuth = r.zn
                        plot.lines[plot.selected].intercept = intercept
                        plot.lines[plot.selected].isOn = true
                        withAnimation(.snappy) { showPlot() }
                    }
                }
            }
            .glassCard(tint: Aegean.teal)
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(L("alt.formulas"))
                Text(verbatim: "LHA = GHA + Lon E (− Lon W)\nsin Hc = sin L · sin d + cos L · cos d · cos LHA\na = (Ho − Hc) × 60")
                    .font(.callout.monospaced()).foregroundStyle(Aegean.foam)
                Text(L("reduce.note")).font(.footnote).foregroundStyle(Aegean.secondary)
            }
            .glassCard()
        }
    }
}

struct ChartSkillsSection: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 16, alignment: .top)], spacing: 16) {
            ForEach(GuideContent.chartSkills, id: \.0) { id, symbol in
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: symbol).font(.title2).foregroundStyle(Aegean.gold).accessibilityHidden(true)
                    SectionTitle(L("skill.\(id).title"))
                    Text(L("skill.\(id).body")).lineSpacing(3).foregroundStyle(Aegean.foam)
                }
                .glassCard()
            }
        }
    }
}
