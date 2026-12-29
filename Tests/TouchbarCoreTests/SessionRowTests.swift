// ---metadata---
// @file Tests/TouchbarCoreTests/SessionRowTests.swift
// @description TCH-03: one entry per session (AC1), which session fills the bar (AC2), the keys beside the R (AC3), and that nothing overlaps (AC4).
// @layer test
// @depends TouchbarCore (Aggregator, SessionRow, BarLayout)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-03)
// ---metadata---

import Testing
@testable import TouchbarCore

struct SessionRowTests {
    private func rec(_ id: String, _ host: HostId = .claude, phase: Phase = .working, updated: Int64 = 0, child: Bool = false) -> SessionRecord {
        SessionRecord(host: host, session: id, cwd: "/w/\(id)", phase: phase, phaseSince: 0, turnStartedAt: nil,
                      updatedAt: updated, child: child)
    }

    private func s(_ id: String, _ state: MascotState = .working, updated: Int64 = 0) -> HostSummary {
        HostSummary(host: .claude, state: state, count: 1, focus: rec(id, updated: updated))
    }

    @Test("AC1: one entry per live session")
    func entries() {
        let all = Aggregator.sessions([rec("a"), rec("b"), rec("c", .codex, child: true)], now: 1_000)
        #expect(all.map(\.key) == ["claude.a", "claude.b", "codex.c"])
        #expect(Aggregator.sessions([rec("a"), rec("kid", child: true)], now: 1_000).map(\.key) == ["claude.a"])
    }

    @Test("AC2: the shown session stays until a tap or its end")
    func pinned() {
        var row = SessionRow()
        row.update([s("a", updated: 2), s("b", updated: 1)])
        #expect(row.shown?.key == "claude.a")
        row.update([s("a", updated: 2), s("b", updated: 9)])
        #expect(row.shown?.key == "claude.a")
        row.select("claude.b")
        #expect(row.shown?.key == "claude.b")
        row.update([s("a", .needsYou, updated: 10), s("b", updated: 9)])
        #expect(row.shown?.key == "claude.b")
        #expect(row.keys.map(\.state) == [.needsYou])
        row.update([s("a", .needsYou, updated: 10)])
        #expect(row.shown?.key == "claude.a")
        #expect(!row.pinned)
    }

    @Test("AC2: without a tap the session that needs you takes the bar")
    func waitingTakesTheBar() {
        var row = SessionRow()
        row.update([s("a", updated: 2), s("b", updated: 1)])
        row.update([s("a", updated: 2), s("b", .needsYou, updated: 3)])
        #expect(row.shown?.key == "claude.b")
        row.update([s("a", .needsYou, updated: 4), s("b", .needsYou, updated: 3)])
        #expect(row.shown?.key == "claude.b")
    }

    @Test("AC3: five keys at most")
    func keys() {
        var row = SessionRow()
        row.update([s("a", updated: 99)])
        #expect(row.keyCount == 0)
        row.update([s("a", updated: 99)] + (1...5).map { s("k\($0)", updated: Int64($0)) })
        #expect(row.keys.count == 5 && row.rest.isEmpty)
        row.select("claude.a")
        row.update([s("a", updated: 99)] + (1...7).map { s("k\($0)", $0 == 1 ? .done : .working, updated: Int64($0)) })
        #expect(row.keys.map(\.key) == ["claude.k4", "claude.k5", "claude.k6", "claude.k7"])
        #expect(row.rest.count == 3 && row.keyCount == 5)
        row.select(row.rest[0].key)
        #expect(row.shown?.key == "claude.k3")
        #expect(row.keys.contains { $0.key == "claude.a" })
    }

    @Test("AC3: a waiting session always has a key", arguments: [1, 4, 7])
    func waitingKey(n: Int) {
        var row = SessionRow()
        let all = [s("a", updated: 99)] + (1...7).map { s("k\($0)", updated: Int64($0)) }
        row.update(all)
        row.select("claude.k7")
        row.update(all.map { $0.key == "claude.k\(n)" ? s("k\(n)", .needsYou, updated: 0) : $0 })
        #expect(n == 7 ? row.shown?.state == .needsYou : row.keys.contains { $0.state == .needsYou })
    }

    @Test("AC4: title, items, keys and R do not overlap", arguments: 0...5)
    func layout(count: Int) {
        let l = BarLayout(width: 1000)
        for title in [120.0, 200, 400] {
            #expect(l.infoX(title: title) + l.infoWidth(title: title, keys: count) <= l.keyX(0, of: count))
            #expect(l.infoWidth(title: title, keys: count) > 0)
        }
        for i in 0..<count {
            let right = l.keyX(i, of: count) + BarLayout.hideWidth
            #expect(right < (i + 1 < count ? l.keyX(i + 1, of: count) : l.hideX))
            #expect(l.keyIndex(x: right - 1, of: count) == i)
        }
        #expect(l.keyIndex(x: l.hideX + 1, of: count) == nil)
    }
}
