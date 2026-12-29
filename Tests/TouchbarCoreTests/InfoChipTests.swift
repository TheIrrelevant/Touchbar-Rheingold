// ---metadata---
// @file Tests/TouchbarCoreTests/InfoChipTests.swift
// @description TCH-03 AC4: the info items of a session, the ones left out without a value, and the ones that drop without room.
// @layer test
// @depends TouchbarCore (InfoItem, InfoChip)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-03)
// ---metadata---

import Testing
@testable import TouchbarCore

struct InfoChipTests {
    private let session = HostSummary(host: .claude, state: .working, count: 1, focus: SessionRecord(
        host: .claude, session: "s", cwd: "/w/data-gateway", phase: .working, phaseSince: 0, turnStartedAt: nil, updatedAt: 0))
    private let details = HostDetails(
        model: "claude-opus-5-6", effort: "high", contextUsed: 306_671, contextWindow: 1_000_000,
        limits: [UsageWindow(minutes: 300, usedPercent: 24, resetsAt: 7_800_000), UsageWindow(minutes: 10080, usedPercent: 33, resetsAt: nil)],
        readAt: 0, branch: "main", startedAt: 0)

    @Test("AC4: the items of a session")
    func standard() {
        let chips = InfoChip.make(InfoItem.standard, session: session, details: details, now: 0)
        #expect(chips.map(\.label) == ["EFFORT", "CONTEXT", "5H", "WEEK", "SESSION"])
        #expect(chips.map(\.value) == ["High", "307k/1M", "24% ↻2h10m", "33%", "data-gateway"])
        #expect(chips.map { $0.gauge != nil } == [false, true, true, true, false])
    }

    @Test("AC4: an item without a value is left out")
    func missing() {
        let bare = HostDetails(contextUsed: 5_000, contextWindow: 200_000, readAt: 0)
        #expect(InfoChip.make(InfoItem.standard, session: session, details: bare, now: 0).map(\.item) == [.context, .session])
        #expect(InfoChip.make(InfoItem.standard, session: session, details: nil, now: 0).map(\.item) == [.session])
    }

    /// 7 pt per letter, 37 for a gauge, 20 for the gap: about what the bar measures.
    private func measure(_ c: InfoChip) -> Double {
        Double(max(c.label.count, c.value.count)) * 7 + (c.gauge == nil ? 0 : 37) + 20
    }

    private func arrange(_ width: Double) -> [(chip: InfoChip, width: Double)] {
        InfoChip.arrange(InfoChip.make(InfoItem.standard, session: session, details: details, now: 0), width: width, measure: measure)
    }

    @Test("AC4: with room every item stands in full")
    func roomy() {
        let row = arrange(700)
        #expect(row.count == 5)
        #expect(row.allSatisfy { $0.width == measure($0.chip) })
    }

    @Test("AC4: a tight bar cuts the name first, then the reset time, then the gauges, then drops the last item")
    func tight() {
        // Full: 62 + 106 + 127 + 85 + 104 = 484; with the short 5H (78) and the least name (70): 401;
        // without the gauges of 5H (41) and WEEK (48): 327.
        let cut = arrange(460)
        #expect(cut.map(\.width) == [62, 106, 127, 85, 80])
        #expect(cut[2].chip.value == "24% ↻2h10m")
        let short = arrange(405)
        #expect(short.count == 5)
        #expect(short[2].chip.value == "24%")
        #expect(short.map(\.width).reduce(0, +) <= 405)
        let plain = arrange(380)
        #expect(plain.map(\.width) == [62, 106, 41, 48, 104])
        #expect(plain.map { $0.chip.gauge != nil } == [false, true, false, false, false])
        let fewer = arrange(320)
        #expect(fewer.map(\.chip.item) == [.effort, .context, .fiveHour, .weekly])
        #expect(fewer[2].chip.value == "24%")
    }

    @Test("AC4: no width is ever exceeded", arguments: stride(from: 0.0, through: 600, by: 25).map { $0 })
    func neverTooWide(width: Double) {
        #expect(arrange(width).map(\.width).reduce(0, +) <= width + 0.001)
    }
}
