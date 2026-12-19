// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import SwiftUI

struct CardsView: View {
    enum Filter: Hashable { case all, practice, topic(Topic) }
    @Environment(ProgressStore.self) private var progress
    @State private var filter: Filter = .all
    @State private var deck = FlashCard.all
    @State private var index = 0
    @State private var flipped = false
    @State private var confirmReset = false

    var body: some View {
        Page(title: L("tab.cards")) {
            ChipBar(items: [.init(value: Filter.all, title: L("cards.all"), id: "filter.all"),
                            .init(value: .practice, title: L("cards.practice"), symbol: "arrow.counterclockwise", id: "filter.practice")]
                    + Topic.allCases.map { .init(value: .topic($0), title: $0.title, symbol: $0.symbol, id: "filter.\($0.rawValue)") },
                    selection: $filter)
            HStack {
                Readout(title: L("cards.mastered"), value: "\(progress.count(.mastered)) / \(FlashCard.all.count)", tint: Aegean.teal, id: "cards.masteredCount")
                Readout(title: L("cards.practice"), value: "\(progress.count(.practice))", tint: Aegean.gold, id: "cards.practiceCount")
            }
            .glassCard(tint: Aegean.teal)
            if deck.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.circle").font(.largeTitle).foregroundStyle(Aegean.teal)
                    Text(L("cards.empty")).multilineTextAlignment(.center).foregroundStyle(Aegean.foam).accessibilityIdentifier("cards.empty")
                }
                .frame(maxWidth: .infinity).glassCard()
            } else {
                cardArea.frame(maxWidth: 640).frame(maxWidth: .infinity)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(L("cards.shuffle"), systemImage: "shuffle") { rebuild(shuffle: true) }.accessibilityIdentifier("cards.shuffle")
                Button(L("cards.reset"), systemImage: "arrow.uturn.backward") { confirmReset = true }.accessibilityIdentifier("cards.reset")
            }
        }
        .alert(L("cards.reset.confirm"), isPresented: $confirmReset) {
            Button(L("common.reset"), role: .destructive) { progress.resetCards(); rebuild(shuffle: false) }
            Button(L("common.cancel"), role: .cancel) {}
        }
        .onChange(of: filter) { rebuild(shuffle: false) }
    }

    private var cardArea: some View {
        let card = deck[index]
        return VStack(spacing: 16) {
            Button { withAnimation(.spring(duration: 0.55, bounce: 0.2)) { flipped.toggle() } } label: {
                FlipCard(card: card, state: progress.cards[card.id], flipped: flipped)
            }
            .buttonStyle(.plain)
            .id(card.id)
            .transition(.opacity)
            .accessibilityLabel(flipped ? card.definition : card.term)
            .accessibilityHint(L("cards.tap"))
            .accessibilityIdentifier("card")
            HStack(spacing: 12) {
                PrimaryButton(title: L("cards.needPractice"), tint: Aegean.gold, id: "card.practice") { mark(card, .practice) }
                PrimaryButton(title: L("cards.markMastered"), tint: Aegean.teal, id: "card.mastered") { mark(card, .mastered) }
            }
            .fixedSize(horizontal: false, vertical: true)
            HStack {
                arrow("chevron.left", L("cards.previous"), "card.previous") { move(-1) }
                Spacer()
                Text(verbatim: "\(index + 1) / \(deck.count)").font(.subheadline.monospacedDigit()).foregroundStyle(Aegean.secondary).accessibilityIdentifier("card.position")
                Spacer()
                arrow("chevron.right", L("cards.next"), "card.next") { move(1) }
            }
        }
    }
    private func arrow(_ symbol: String, _ label: String, _ id: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.headline).foregroundStyle(Aegean.foam).frame(width: 64, height: 46)
                .aegeanGlass(cornerRadius: 23, interactive: true).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(label).accessibilityIdentifier(id)
    }
    private func move(_ d: Int) {
        withAnimation(.snappy) { flipped = false; index = (index + d + deck.count) % deck.count }
    }
    private func mark(_ card: FlashCard, _ state: CardState) {
        progress.mark(card, state)
        if filter == .practice, state == .mastered {
            withAnimation(.snappy) { flipped = false; deck.remove(at: index); index = deck.isEmpty ? 0 : index % deck.count }
        } else { move(1) }
    }
    private func rebuild(shuffle: Bool) {
        let cards = FlashCard.all.filter {
            switch filter {
            case .all: true
            case .practice: progress.cards[$0.id] == .practice
            case .topic(let t): $0.topic == t
            }
        }
        withAnimation(.snappy) { deck = shuffle ? cards.shuffled() : cards; index = 0; flipped = false }
    }
}

/// Two faces turning around the vertical axis.
struct FlipCard: View {
    let card: FlashCard
    let state: CardState?
    let flipped: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        ZStack {
            face(front: true).modifier(FlipFace(angle: reduceMotion ? 0 : (flipped ? 180 : 0))).opacity(reduceMotion && flipped ? 0 : 1)
            face(front: false).modifier(FlipFace(angle: reduceMotion ? 0 : (flipped ? 0 : -180))).opacity(reduceMotion && !flipped ? 0 : 1)
        }
        .contentShape(Rectangle())
    }
    private func face(front: Bool) -> some View {
        VStack(spacing: 14) {
            HStack {
                Label(card.topic.title, systemImage: card.topic.symbol).font(.caption.weight(.semibold)).foregroundStyle(Aegean.secondary)
                Spacer()
                if let state {
                    Image(systemName: state == .mastered ? "checkmark.seal.fill" : "arrow.counterclockwise.circle.fill")
                        .foregroundStyle(state == .mastered ? Aegean.teal : Aegean.gold)
                }
            }
            Spacer(minLength: 0)
            if front {
                Image(systemName: card.topic.symbol).font(.system(size: 40, weight: .light)).foregroundStyle(Aegean.gold)
                Text(card.term).font(.title.bold()).foregroundStyle(Aegean.foam)
            } else {
                Text(card.term).font(.headline).foregroundStyle(Aegean.gold)
                Text(card.definition).font(.title3).foregroundStyle(Aegean.foam)
            }
            Spacer(minLength: 0)
            Label(L("cards.tap"), systemImage: "hand.tap").font(.caption).foregroundStyle(Aegean.secondary)
        }
        .multilineTextAlignment(.center)
        .padding(22).frame(maxWidth: .infinity, minHeight: 330)
        .background(LinearGradient(colors: front ? [Aegean.cobalt.opacity(0.75), Aegean.pelagic.opacity(0.9)] : [Aegean.pelagic, Aegean.cobalt.opacity(0.8)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
            .strokeBorder(LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.1), Aegean.gold.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
        .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
    }
}

/// Rotates a face and hides it once it has turned past the edge.
struct FlipFace: ViewModifier, Animatable {
    nonisolated var angle: Double
    nonisolated var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }
    nonisolated init(angle: Double) { self.angle = angle }
    func body(content: Content) -> some View {
        content.opacity(abs(angle) < 90 ? 1 : 0)
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
    }
}
