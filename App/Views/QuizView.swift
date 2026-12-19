// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd

import SwiftUI

struct QuizView: View {
    @Environment(ProgressStore.self) private var progress
    @State private var session: QuizSession?
    @State private var confirmReset = false

    var body: some View {
        Page(title: L("tab.test")) {
            Group {
                if let session {
                    if session.finished { summary(session) } else { question(session) }
                } else { start }
            }
            .frame(maxWidth: 720).frame(maxWidth: .infinity)
        }
        .alert(L("quiz.reset.confirm"), isPresented: $confirmReset) {
            Button(L("common.reset"), role: .destructive) { progress.resetQuiz() }
            Button(L("common.cancel"), role: .cancel) {}
        }
    }

    private var start: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    LogoMark(size: 64)
                    SectionTitle(L("quiz.title"))
                }
                Text(L("quiz.intro")).lineSpacing(3).foregroundStyle(Aegean.foam)
                PrimaryButton(title: L("quiz.start"), symbol: "play.fill", id: "quiz.start") { begin() }
            }
            .glassCard()
            HStack {
                Readout(title: L("quiz.best"), value: "\(progress.bestScore)%", tint: Aegean.gold, id: "quiz.best")
                Readout(title: L("quiz.attempts"), value: "\(progress.attempts)", id: "quiz.attempts")
                if progress.attempts > 0 {
                    Button(L("common.reset")) { confirmReset = true }.buttonStyle(.glass).accessibilityIdentifier("quiz.reset")
                }
            }
            .glassCard(tint: Aegean.teal)
            Text(L("quiz.disclaimer")).font(.footnote).foregroundStyle(Aegean.secondary)
        }
    }

    private func question(_ s: QuizSession) -> some View {
        let item = s.current
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(L("quiz.progress", s.index + 1, s.items.count)).accessibilityIdentifier("quiz.progress")
                    Spacer()
                    Label(item.question.topic.title, systemImage: item.question.topic.symbol)
                }
                .font(.caption.weight(.semibold)).foregroundStyle(Aegean.secondary)
                ProgressView(value: Double(s.index + (item.chosen == nil ? 0 : 1)), total: Double(s.items.count)).tint(Aegean.gold)
                Text(item.question.prompt).font(.title3.weight(.semibold)).foregroundStyle(Aegean.foam).accessibilityIdentifier("quiz.prompt")
            }
            .glassCard()
            ForEach(Array(item.order.enumerated()), id: \.element) { position, option in
                optionButton(s, item, option, position)
            }
            if let chosen = item.chosen {
                VStack(alignment: .leading, spacing: 8) {
                    Label(L(chosen == 0 ? "quiz.right" : "quiz.wrong"), systemImage: chosen == 0 ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.headline).foregroundStyle(chosen == 0 ? Aegean.teal : Aegean.coral).accessibilityIdentifier("quiz.verdict")
                    Text(item.question.explanation).foregroundStyle(Aegean.foam).accessibilityIdentifier("quiz.explanation")
                    PrimaryButton(title: L(s.index + 1 == s.items.count ? "quiz.finish" : "quiz.next"), id: "quiz.next") {
                        withAnimation(.snappy) { s.next() }
                        if s.finished { progress.record(scorePercent: s.percent) }
                    }
                }
                .glassCard(tint: chosen == 0 ? Aegean.teal : Aegean.coral)
            }
        }
    }

    private func optionButton(_ s: QuizSession, _ item: QuizSession.Item, _ option: Int, _ position: Int) -> some View {
        let answered = item.chosen != nil
        let mark: Color? = !answered ? nil : option == 0 ? Aegean.teal : option == item.chosen ? Aegean.coral : nil
        return Button { withAnimation(.snappy) { s.answer(option) } } label: {
            HStack(spacing: 12) {
                Text(verbatim: ["A", "B", "C", "D"][position]).font(.headline).foregroundStyle(Aegean.gold)
                Text(item.question.option(option)).foregroundStyle(Aegean.foam).multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                if let mark { Image(systemName: option == 0 ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(mark) }
            }
            .padding(16).frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .aegeanGlass(cornerRadius: 18, tint: mark ?? Aegean.cobalt, interactive: !answered)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!answered)
        .accessibilityIdentifier("quiz.option.\(position)")
    }

    private func summary(_ s: QuizSession) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(spacing: 14) {
                ZStack {
                    Circle().stroke(.white.opacity(0.15), lineWidth: 14)
                    Circle().trim(from: 0, to: Double(s.percent) / 100).stroke(s.percent >= 70 ? Aegean.teal : Aegean.gold, style: StrokeStyle(lineWidth: 14, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack {
                        Text(verbatim: "\(s.percent)%").font(.largeTitle.bold().monospacedDigit()).foregroundStyle(Aegean.foam).accessibilityIdentifier("quiz.percent")
                        Text(verbatim: "\(s.score) / \(s.items.count)").foregroundStyle(Aegean.secondary)
                    }
                }
                .frame(width: 170, height: 170).padding(.top, 8)
                Text(L(s.percent >= 70 ? "quiz.passed" : "quiz.keepgoing")).multilineTextAlignment(.center).foregroundStyle(Aegean.foam)
                PrimaryButton(title: L("quiz.again"), symbol: "arrow.clockwise", id: "quiz.again") { begin() }
                PrimaryButton(title: L("quiz.done"), tint: Aegean.seafoam, id: "quiz.done") { withAnimation(.snappy) { session = nil } }
            }
            .frame(maxWidth: .infinity).glassCard()
            VStack(alignment: .leading, spacing: 14) {
                SectionTitle(L("quiz.review"))
                ForEach(Array(s.items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: item.chosen == 0 ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(item.chosen == 0 ? Aegean.teal : Aegean.coral)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.question.prompt).font(.subheadline).foregroundStyle(Aegean.foam)
                            Text(item.question.option(0)).font(.subheadline.weight(.semibold)).foregroundStyle(Aegean.secondary)
                        }
                    }
                }
            }
            .glassCard()
        }
    }
    private func begin() { withAnimation(.snappy) { session = QuizSession(shuffled: !AstraNavApp.isUITesting) } }
}
