// ---metadata---
// @file Tests/TouchbarCoreTests/AggregatorTests.swift
// @description Reader rules: per-record state and decay windows, staleness, per-host priority, focus choice, children, fixed host order.
// @layer business
// @depends TouchbarCore (Aggregator, StatusTiming)
// last-updated: 2026-12-12
// last-model: claude-opus-5-5
// last-change: Codex internal sessions, Codex 30 min idle close, boot rule (ADR 0010 amendment 3); earlier: agy idle close after 3 min (ADR 0010 amendment 1); earlier: create (slice 1b.1)
// ---metadata---

import Testing
@testable import TouchbarCore

struct AggregatorTests {
    private let now: Int64 = 100_000_000

    private func rec(_ host: HostId = .claude, _ id: String = "a", phase: Phase, since: Int64 = 0,
                     updated: Int64 = 0, child: Bool = false, cwd: String? = nil) -> SessionRecord {
        SessionRecord(host: host, session: id, cwd: cwd ?? "/w/\(id)", phase: phase, phaseSince: now - since,
                      turnStartedAt: nil, updatedAt: now - updated, child: child)
    }

    @Test func phaseToState() {
        #expect(Aggregator.state(of: rec(phase: .idle), now: now) == .ready)
        #expect(Aggregator.state(of: rec(phase: .working), now: now) == .working)
        #expect(Aggregator.state(of: rec(phase: .waiting), now: now) == .needsYou)
        #expect(Aggregator.state(of: rec(phase: .waiting, child: true), now: now) == .working)
    }

    @Test func stoppedDecays() {
        #expect(Aggregator.state(of: rec(phase: .stopped, since: 1_000), now: now) == .working)
        #expect(Aggregator.state(of: rec(phase: .stopped, since: 5_000), now: now) == .done)
        #expect(Aggregator.state(of: rec(phase: .stopped, since: 61_000), now: now) == .ready)
    }

    @Test func stuckAndStale() {
        #expect(Aggregator.state(of: rec(phase: .working, updated: 21 * 60_000), now: now) == .ready)
        #expect(Aggregator.state(of: rec(phase: .working, updated: 13 * 3_600_000), now: now) == nil)
    }

    @Test func agyClosesAfterThreeIdleMinutes() {
        // now - updatedAt: 2 min shows, 4 min is closed; a working agy turn is never closed by this rule.
        let t = now
        #expect(Aggregator.state(of: rec(.agy, phase: .stopped, since: 2 * 60_000, updated: 2 * 60_000), now: t) == .ready)
        #expect(Aggregator.state(of: rec(.agy, phase: .stopped, since: 4 * 60_000, updated: 4 * 60_000), now: t) == nil)
        #expect(Aggregator.state(of: rec(.agy, phase: .idle, updated: 4 * 60_000), now: t) == nil)
        #expect(Aggregator.state(of: rec(.agy, phase: .working, updated: 4 * 60_000), now: t) == .working)
        #expect(Aggregator.state(of: rec(.claude, phase: .stopped, since: 4 * 60_000, updated: 4 * 60_000), now: t) == .ready)
    }

    @Test func mostUrgentWinsAndFocusIsNewest() throws {
        let s = Aggregator.summarize([
            rec(.claude, "old", phase: .waiting, updated: 50),
            rec(.claude, "new", phase: .waiting, updated: 10),
            rec(.claude, "busy", phase: .working, updated: 1),
        ], now: now)
        let h = try #require(s.hosts.first)
        #expect(h.state == .needsYou)
        #expect(h.count == 3)
        #expect(h.focus.session == "new")
    }

    @Test func childrenNeverFocusWhenAdultsExist() throws {
        let s = Aggregator.summarize([
            rec(.cursor, "kid", phase: .working, updated: 1, child: true),
            rec(.cursor, "me", phase: .idle, updated: 9),
        ], now: now)
        let h = try #require(s.hosts.first)
        #expect(h.state == .ready)
        #expect(h.focus.session == "me")
    }

    @Test func fixedHostOrderAndStaleHostsDropped() {
        let s = Aggregator.summarize([
            rec(.cursor, "p", phase: .working),
            rec(.claude, "c", phase: .idle),
            rec(.codex, "x", phase: .working, updated: 13 * 3_600_000),
        ], now: now)
        #expect(s.hosts.map(\.host) == [.claude, .cursor])
        #expect(s.mostUrgent == .working)
    }

    @Test func codexCloseRules() {
        // Internal agents under ~/.codex never show; a Codex record idle 30 min closes even while working; other hosts keep 20 min stuck / 12 h stale.
        #expect(Aggregator.state(of: rec(.codex, phase: .working, cwd: "/Users/u/.codex/memories"), now: now) == nil)
        #expect(Aggregator.state(of: rec(.codex, phase: .working, cwd: "/Users/u/.codexfoo"), now: now) == .working)
        #expect(Aggregator.state(of: rec(.codex, phase: .working, updated: 29 * 60_000), now: now) == .ready)
        #expect(Aggregator.state(of: rec(.codex, phase: .working, updated: 31 * 60_000), now: now) == nil)
        #expect(Aggregator.state(of: rec(.claude, phase: .working, updated: 31 * 60_000), now: now) == .ready)
    }

    @Test func recordsOlderThanTheBootAreIgnored() {
        var timing = StatusTiming.standard
        timing.bootAtMs = now - 60_000
        #expect(Aggregator.state(of: rec(phase: .idle, updated: 120_000), now: now, timing: timing) == nil)
        #expect(Aggregator.state(of: rec(phase: .idle, updated: 30_000), now: now, timing: timing) == .ready)
    }
}
