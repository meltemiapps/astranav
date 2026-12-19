// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import SwiftUI

struct TheoryView: View {
    enum Section: String, CaseIterable { case sphere, altitude, lessons }
    @State private var section: Section = .sphere
    var body: some View {
        Page(title: L("tab.theory")) {
            ChipBar(items: [.init(value: .sphere, title: L("theory.sphere"), symbol: "globe", id: "theory.sphere"),
                            .init(value: .altitude, title: L("theory.altitude"), symbol: "plusminus", id: "theory.altitude"),
                            .init(value: .lessons, title: L("theory.lessons"), symbol: "book", id: "theory.lessons")],
                    selection: $section)
            switch section {
            case .sphere: SphereSection()
            case .altitude: AltitudeSection()
            case .lessons: LessonsSection()
            }
        }
        .navigationDestination(for: Lesson.self) { LessonView(lesson: $0) }
    }
}

struct SphereSection: View {
    @State private var latitude = 37.0
    @State private var declination = 20.0
    @State private var lha = 45.0
    @State private var yaw = 215.0
    @State private var dragStart: Double?

    var body: some View {
        let r = NavMath.reduce(latitude: latitude, declination: declination, lha: lha)
        TwoPane {
            VStack(spacing: 10) {
                SphereCanvas(latitude: latitude, declination: declination, lha: lha, yaw: yaw)
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: 520)
                    .contentShape(Rectangle())
                    .simultaneousGesture(DragGesture(minimumDistance: 10)
                        .onChanged { g in
                            let start = dragStart ?? yaw
                            dragStart = start
                            yaw = NavMath.normalized360(start + g.translation.width * 0.5)
                        }
                        .onEnded { _ in dragStart = nil })
                    .accessibilityElement()
                    .accessibilityLabel(L("sphere.a11y", NavFormat.angle(r.hc), NavFormat.bearing(r.zn)))
                    .accessibilityIdentifier("sphere.canvas")
                Text(L("sphere.hint")).font(.caption).foregroundStyle(Aegean.secondary)
            }
            .frame(maxWidth: .infinity)
            .glassCard()
        } second: {
            HStack {
                Readout(title: L("sphere.hc"), value: NavFormat.angle(r.hc), tint: Aegean.gold, id: "sphere.hc")
                Readout(title: L("sphere.zn"), value: NavFormat.bearing(r.zn), tint: Aegean.gold, id: "sphere.zn")
            }
            .glassCard(tint: Aegean.teal)
            VStack(spacing: 14) {
                ValueRow(title: L("field.latitude"), value: NavFormat.latitude(latitude), number: $latitude, range: -80...80, step: 1, id: "sphere.lat")
                ValueRow(title: L("field.declination"), value: NavFormat.latitude(declination), number: $declination, range: -80...80, step: 1, id: "sphere.dec")
                ValueRow(title: L("field.lha"), value: NavFormat.angle(lha), number: $lha, range: 0...359, step: 1, id: "sphere.lha")
            }
            .glassCard()
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(L("sphere.triangle.title"))
                Text(L(r.hc < 0 ? "sphere.below" : "sphere.triangle.body")).font(.body).foregroundStyle(Aegean.foam)
            }
            .glassCard()
        }
    }
}

/// Celestial sphere seen from outside, with the observer's horizon level. Solid lines are on the near side.
struct SphereCanvas: View {
    struct V { var n, e, z: Double }
    let latitude, declination, lha, yaw: Double
    private let tilt = 20.0

    var body: some View {
        Canvas { ctx, size in
            let radius = min(size.width, size.height) * 0.42
            let centre = CGPoint(x: size.width / 2, y: size.height / 2)
            let sp = NavMath.sind(tilt), cp = NavMath.cosd(tilt), sa = NavMath.sind(yaw), ca = NavMath.cosd(yaw)
            func project(_ v: V) -> (CGPoint, Bool) {
                let x = v.n * sa - v.e * ca
                let y = -v.n * sp * ca - v.e * sp * sa + v.z * cp
                let depth = v.n * cp * ca + v.e * cp * sa + v.z * sp
                return (CGPoint(x: centre.x + x * radius, y: centre.y - y * radius), depth >= -0.0001)
            }
            /// Equatorial coordinates to the observer's horizon frame.
            func body(_ dec: Double, _ t: Double) -> V {
                let l = latitude
                return V(n: NavMath.cosd(l) * NavMath.sind(dec) - NavMath.sind(l) * NavMath.cosd(dec) * NavMath.cosd(t),
                         e: -NavMath.cosd(dec) * NavMath.sind(t),
                         z: NavMath.sind(l) * NavMath.sind(dec) + NavMath.cosd(l) * NavMath.cosd(dec) * NavMath.cosd(t))
            }
            func horizon(_ alt: Double, _ az: Double) -> V {
                V(n: NavMath.cosd(alt) * NavMath.cosd(az), e: NavMath.cosd(alt) * NavMath.sind(az), z: NavMath.sind(alt))
            }
            func draw(_ points: [V], _ color: Color, _ width: CGFloat) {
                var front = Path(), back = Path(), last: Bool?, lastPoint = CGPoint.zero
                for v in points {
                    let (p, near) = project(v)
                    if last == nil { front.move(to: p); back.move(to: p) }
                    else if near { if last == false { front.move(to: lastPoint) }; front.addLine(to: p) }
                    else { if last == true { back.move(to: lastPoint) }; back.addLine(to: p) }
                    last = near; lastPoint = p
                }
                ctx.stroke(back, with: .color(color.opacity(0.4)), style: StrokeStyle(lineWidth: width * 0.8, dash: [4, 4]))
                ctx.stroke(front, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
            func label(_ text: String, _ v: V, _ color: Color, push: CGFloat = 14) {
                let (p, _) = project(v)
                let dx = p.x - centre.x, dy = p.y - centre.y, len = max(1, hypot(dx, dy))
                ctx.draw(Text(text).font(.footnote.bold()).foregroundStyle(color),
                         at: CGPoint(x: p.x + dx / len * push, y: p.y + dy / len * push - 2))
            }
            func dot(_ v: V, _ color: Color, _ r: CGFloat) {
                let (p, near) = project(v)
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)), with: .color(color.opacity(near ? 1 : 0.55)))
            }

            let ball = Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius, width: 2 * radius, height: 2 * radius))
            ctx.fill(ball, with: .radialGradient(Gradient(colors: [Aegean.cerulean.opacity(0.28), Aegean.pelagic.opacity(0.35)]),
                                                 center: CGPoint(x: centre.x - radius * 0.4, y: centre.y - radius * 0.5), startRadius: 4, endRadius: radius * 1.7))
            ctx.stroke(ball, with: .color(.white.opacity(0.45)), lineWidth: 1)

            let full = stride(from: 0.0, through: 360, by: 4)
            // Horizon disc
            var disc = Path()
            for (i, a) in full.enumerated() { let p = project(horizon(0, a)).0; if i == 0 { disc.move(to: p) } else { disc.addLine(to: p) } }
            ctx.fill(disc, with: .color(Aegean.teal.opacity(0.16)))
            draw(full.map { horizon(0, $0) }, Aegean.teal, 1.8)
            draw(full.map { body(0, $0) }, Aegean.seafoam, 1.5)                                            // celestial equator
            draw(full.map { V(n: NavMath.cosd($0), e: 0, z: NavMath.sind($0)) }, .white.opacity(0.35), 1)     // observer's meridian
            draw(full.map { body(declination, $0) }, Aegean.gold.opacity(0.45), 1)                         // daily path

            // Navigational triangle
            let poleDec: Double = latitude >= 0 ? 90 : -90
            let x = body(declination, lha), pole = body(poleDec, 0), zenith = V(n: 0, e: 0, z: 1)
            let (hc, zn) = NavMath.reduce(latitude: latitude, declination: declination, lha: lha)
            let pz = stride(from: 0.0, through: 1, by: 0.04).map { horizon(90 - $0 * (90 - abs(latitude)), latitude >= 0 ? 0 : 180) }
            let px = stride(from: 0.0, through: 1, by: 0.04).map { body(poleDec + $0 * (declination - poleDec), lha) }
            let zx = stride(from: 0.0, through: 1, by: 0.04).map { horizon(90 + $0 * (hc - 90), zn) }
            var tri = Path()
            for (i, v) in (pz + px + zx.reversed()).enumerated() { let p = project(v).0; if i == 0 { tri.move(to: p) } else { tri.addLine(to: p) } }
            tri.closeSubpath()
            ctx.fill(tri, with: .color(Aegean.gold.opacity(0.16)))
            draw(pz, Aegean.gold, 2.4); draw(px, Aegean.gold, 2.4); draw(zx, Aegean.gold, 2.4)
            // Altitude above the horizon
            draw(stride(from: 0.0, through: 1, by: 0.05).map { horizon($0 * hc, zn) }, Aegean.coral, 2.4)

            for (t, a) in [("N", 0.0), ("E", 90), ("S", 180), ("W", 270)] { label(t, horizon(0, a), Aegean.teal, push: 12) }
            dot(zenith, .white, 4); label("Z", zenith, .white)
            dot(pole, .white, 4); label("P", pole, .white)
            let (star, _) = project(x)
            ctx.fill(Path(ellipseIn: CGRect(x: star.x - 13, y: star.y - 13, width: 26, height: 26)), with: .color(Aegean.gold.opacity(0.25)))
            dot(x, Aegean.gold, 7); label("X", x, Aegean.gold, push: 20)
        }
    }
}

struct AltitudeSection: View {
    @State private var c = AltitudeCorrection()
    var body: some View {
        TwoPane {
            VStack(alignment: .leading, spacing: 14) {
                SectionTitle(L("alt.inputs"))
                HStack {
                    Text(L("alt.body")).font(.subheadline).foregroundStyle(Aegean.secondary)
                    Spacer()
                    Picker(L("alt.body"), selection: $c.body) {
                        ForEach(SightBody.allCases) { Text(L("body.\($0.rawValue)")).tag($0) }
                    }
                    .pickerStyle(.menu).fixedSize().accessibilityIdentifier("alt.body")
                }
                ValueRow(title: L("alt.hs"), value: NavFormat.angle(c.sextantAltitude), number: $c.sextantAltitude, range: 5...89, step: 0.1, fine: 0.1 / 60, id: "alt.hs")
                ValueRow(title: L("alt.ie"), value: ieText, number: $c.indexErrorOnArc, range: -5...5, step: 0.1, id: "alt.ie")
                ValueRow(title: L("alt.eye"), value: L("unit.metres", NavFormat.number(c.heightOfEye)), number: $c.heightOfEye, range: 0...30, step: 0.5, fine: 0.1, id: "alt.eye")
                if c.body.isSun {
                    ValueRow(title: L("alt.sunsd"), value: NavFormat.number(c.sunSemiDiameter) + "′", number: $c.sunSemiDiameter, range: 15.7...16.3, step: 0.1, id: "alt.sd")
                }
                if c.body.isMoon {
                    ValueRow(title: L("alt.moonhp"), value: NavFormat.number(c.moonHorizontalParallax) + "′", number: $c.moonHorizontalParallax, range: 53.9...61.5, step: 0.1, id: "alt.hp")
                }
            }
            .glassCard()
        } second: {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(L("alt.working"))
                total("Hs", c.sextantAltitude, Aegean.foam)
                line(L("alt.row.ie"), c.indexCorrection)
                line(L("alt.row.dip"), c.dipCorrection)
                total("Ha", c.apparentAltitude, Aegean.seafoam)
                line(L("alt.row.refraction"), c.refractionCorrection)
                if c.body != .star {
                    line(L("alt.row.sd"), c.semiDiameterCorrection)
                    line(L("alt.row.parallax"), c.parallaxCorrection)
                }
                total("Ho", c.observedAltitude, Aegean.gold)
            }
            .glassCard(tint: Aegean.teal)
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(L("alt.formulas"))
                Text(verbatim: "Dip = 1.76′ × √h\nR = 1.002′ ÷ tan(Ha + 7.32 ÷ (Ha + 4.32))\nPA = HP × cos Ha\nSD☾ = 0.2724 × HP")
                    .font(.callout.monospaced()).foregroundStyle(Aegean.foam)
                Text(L("alt.note")).font(.footnote).foregroundStyle(Aegean.secondary)
            }
            .glassCard()
        }
    }
    private var ieText: String {
        let v = abs((c.indexErrorOnArc * 10).rounded() / 10)
        return v == 0 ? "0" + "′" : L(c.indexErrorOnArc > 0 ? "alt.ie.on" : "alt.ie.off", NavFormat.number(v))
    }
    private func line(_ title: String, _ minutes: Double) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.subheadline).foregroundStyle(Aegean.secondary)
            Spacer(minLength: 8)
            Text(NavFormat.signedMinutes(minutes)).font(.body.monospacedDigit()).foregroundStyle(Aegean.foam)
        }
        .accessibilityElement(children: .combine)
    }
    private func total(_ name: String, _ degrees: Double, _ tint: Color) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(name).font(.headline)
            Text(L("alt.name.\(name.lowercased())")).font(.caption).foregroundStyle(Aegean.secondary)
            Spacer(minLength: 8)
            Text(NavFormat.angle(degrees)).font(.title3.bold().monospacedDigit()).accessibilityIdentifier("alt.result.\(name)")
        }
        .foregroundStyle(tint)
        .padding(.vertical, 4)
        .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.18)).frame(height: 1) }
    }
}

struct LessonsSection: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 16, alignment: .top)], spacing: 16) {
            ForEach(Lesson.all) { lesson in
                NavigationLink(value: lesson) {
                    HStack(spacing: 14) {
                        Image(systemName: lesson.symbol).font(.title2).foregroundStyle(Aegean.gold).frame(width: 34)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(lesson.title).font(.headline).foregroundStyle(Aegean.foam)
                            Text(lesson.summary).font(.subheadline).foregroundStyle(Aegean.secondary)
                        }
                        .multilineTextAlignment(.leading)
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Aegean.secondary)
                    }
                    .padding(18).frame(maxWidth: .infinity, minHeight: 96, alignment: .leading)
                    .aegeanGlass(interactive: true)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("lesson.\(lesson.id)")
            }
        }
    }
}

struct LessonView: View {
    let lesson: Lesson
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label(lesson.summary, systemImage: lesson.symbol).font(.headline).foregroundStyle(Aegean.gold)
                ForEach(lesson.paragraphs, id: \.self) {
                    Text($0).font(.body).lineSpacing(4).foregroundStyle(Aegean.foam)
                }
            }
            .glassCard()
            .frame(maxWidth: 720).padding(18).frame(maxWidth: .infinity)
            .accessibilityElement(children: .contain).accessibilityIdentifier("lesson.detail")
        }
        .background(AegeanBackground())
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
