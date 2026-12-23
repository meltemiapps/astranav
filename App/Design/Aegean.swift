// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import SwiftUI

/// Aegean palette: deep sea blues and teal, with the gold of the star in the icon.
enum Aegean {
    static let navy = Color(hex: 0x020D1A)
    static let pelagic = Color(hex: 0x03254C)
    static let cobalt = Color(hex: 0x005F99)
    static let cerulean = Color(hex: 0x00A8E8)
    static let teal = Color(hex: 0x2EC4B6)
    static let seafoam = Color(hex: 0x48CAE4)
    static let foam = Color(hex: 0xEAF8FC)
    static let gold = Color(hex: 0xF2C66D)
    static let coral = Color(hex: 0xFF8A80)
    static let secondary = Color(hex: 0xB9D6E4)
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// Deep sea with the faint chart rings of the icon.
struct AegeanBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Aegean.pelagic, Aegean.navy], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Aegean.cobalt.opacity(0.6), .clear], center: .init(x: 0.15, y: 0.05), startRadius: 10, endRadius: 560)
            RadialGradient(colors: [Aegean.teal.opacity(0.18), .clear], center: .init(x: 0.95, y: 0.8), startRadius: 10, endRadius: 480)
            Canvas { ctx, size in
                let c = CGPoint(x: size.width * 0.85, y: size.height * 0.12)
                for i in 1...7 {
                    let r = CGFloat(i) * 95
                    ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(Aegean.seafoam.opacity(0.07)), lineWidth: 1)
                }
                for i in 0..<12 {
                    let a = Double(i) * .pi / 6
                    var p = Path(); p.move(to: c); p.addLine(to: CGPoint(x: c.x + cos(a) * 665, y: c.y + sin(a) * 665))
                    ctx.stroke(p, with: .color(Aegean.seafoam.opacity(0.05)), lineWidth: 1)
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Liquid Glass surface with a specular top-left rim and a crisp 1 pt border.
struct AegeanGlass: ViewModifier {
    var cornerRadius: CGFloat
    var tint: Color
    var interactive: Bool
    @Environment(\.colorSchemeContrast) private var contrast
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .glassEffect(.regular.tint(tint.opacity(contrast == .increased ? 0.6 : 0.3)).interactive(interactive), in: shape)
            .overlay(
                shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.6), .white.opacity(0.12), .white.opacity(0.2)],
                                                  startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                    .allowsHitTesting(false))
    }
}

extension View {
    func aegeanGlass(cornerRadius: CGFloat = 22, tint: Color = Aegean.cobalt, interactive: Bool = false) -> some View {
        modifier(AegeanGlass(cornerRadius: cornerRadius, tint: tint, interactive: interactive))
    }
    /// A padded glass card that fills the available width.
    func glassCard(tint: Color = Aegean.cobalt) -> some View {
        padding(18).frame(maxWidth: .infinity, alignment: .leading).aegeanGlass(tint: tint)
    }
}

struct LogoMark: View {
    var size: CGFloat = 34
    var body: some View {
        Image("Logo").resizable().scaledToFit().frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 1))
            .accessibilityLabel("Αστροναυτιλία")
            .accessibilityIdentifier("logo")
    }
}

/// Scrolling page used by every tab: logo in the header, sea behind, readable width.
struct Page<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) { content }
                .frame(maxWidth: 1080).padding(.horizontal, 18).padding(.vertical, 12)
                .frame(maxWidth: .infinity)
        }
        .background(AegeanBackground())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { LogoMark(size: 32) }.sharedBackgroundVisibility(.hidden)
        }
    }
}

/// Side by side when there is room, stacked when there is not.
struct TwoPane<A: View, B: View>: View {
    @ViewBuilder var first: A
    @ViewBuilder var second: B
    @State private var width: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        let wide = width >= 720 && !typeSize.isAccessibilitySize
        let layout = wide ? AnyLayout(HStackLayout(alignment: .top, spacing: 18)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 18))
        layout {
            VStack(alignment: .leading, spacing: 18) { first }.frame(maxWidth: .infinity, alignment: .topLeading)
            VStack(alignment: .leading, spacing: 18) { second }.frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}

/// A row of glass chips that scrolls when it does not fit.
struct ChipBar<Value: Hashable>: View {
    struct Item { let value: Value; let title: String; var symbol: String?; let id: String }
    let items: [Item]
    @Binding var selection: Value
    var body: some View {
        ScrollViewReader { reader in ScrollView(.horizontal) {
            HStack(spacing: 10) {
                ForEach(items, id: \.value) { item in
                    let on = item.value == selection
                    Button { withAnimation(.snappy) { selection = item.value } } label: {
                        HStack(spacing: 6) {
                            if let s = item.symbol { Image(systemName: s).imageScale(.small) }
                            Text(item.title).fixedSize()
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(on ? Aegean.navy : Aegean.foam)
                        .padding(.horizontal, 15).frame(minHeight: 44)
                        .background(on ? AnyShapeStyle(Aegean.gold) : AnyShapeStyle(.clear), in: Capsule())
                        .aegeanGlass(cornerRadius: 22, tint: on ? Aegean.gold : Aegean.cobalt, interactive: true)
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                    .accessibilityIdentifier(item.id)
                    .id(item.value)
                }
            }
            .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .onChange(of: selection) { withAnimation(.snappy) { reader.scrollTo(selection, anchor: .center) } }
        }
    }
}

/// Label, value, slider and fine step buttons.
struct ValueRow: View {
    let title: String
    let value: String
    @Binding var number: Double
    let range: ClosedRange<Double>
    var step: Double
    var fine: Double?
    let id: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ViewThatFits(in: .horizontal) {
                HStack { label; Spacer(minLength: 8); readout }
                VStack(alignment: .leading, spacing: 2) { label; readout }
            }
            HStack(spacing: 10) {
                stepButton("minus", -1)
                // Rounded here instead of with `step:`, which would draw hundreds of tick marks under the track.
                Slider(value: Binding(get: { number }, set: { number = min(range.upperBound, ($0 / step).rounded() * step) }), in: range) { Text(title) }
                    .tint(Aegean.seafoam)
                    .accessibilityValue(value)
                    .accessibilityIdentifier("\(id).slider")
                stepButton("plus", 1)
            }
        }
    }
    private var label: some View { Text(title).font(.subheadline).foregroundStyle(Aegean.secondary) }
    private var readout: some View {
        Text(value).font(.body.weight(.semibold).monospacedDigit()).foregroundStyle(Aegean.foam)
            .accessibilityIdentifier("\(id).value")
    }
    private func stepButton(_ symbol: String, _ sign: Double) -> some View {
        Button { number = min(range.upperBound, max(range.lowerBound, number + sign * (fine ?? step))) } label: {
            Image(systemName: symbol).font(.footnote.weight(.bold)).foregroundStyle(Aegean.foam)
                .frame(width: 44, height: 44).contentShape(Circle())
                .background(Circle().fill(.white.opacity(0.1)).padding(5))
                .overlay(Circle().strokeBorder(.white.opacity(0.25), lineWidth: 1).padding(5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title) \(sign > 0 ? "+" : "−")")
        .accessibilityIdentifier("\(id).\(sign > 0 ? "plus" : "minus")")
    }
}

struct PrimaryButton: View {
    let title: String
    var symbol: String?
    var tint: Color = Aegean.gold
    let id: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let symbol { Image(systemName: symbol) }
                Text(title).multilineTextAlignment(.center)
            }
            .font(.headline).foregroundStyle(Aegean.navy)
            .padding(.horizontal, 16).padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(tint, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.9), .white.opacity(0.1)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.title3.bold()).foregroundStyle(Aegean.foam).accessibilityAddTraits(.isHeader) }
}

struct Readout: View {
    let title: String
    let value: String
    var tint: Color = Aegean.foam
    let id: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(Aegean.secondary)
            Text(value).font(.title3.weight(.bold).monospacedDigit()).foregroundStyle(tint)
                .minimumScaleFactor(0.7).accessibilityIdentifier(id)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
