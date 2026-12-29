// ---metadata---
// @file Sources/TouchbarCore/Status/Aggregator.swift
// @description Pure reader logic: derives each record's mascot state from its phase and age, then one summary per host (most urgent state, focus session, count).
// @layer business
// @depends Status/Snapshot.swift, Contract/SessionRecord.swift, ARCHITECTURE.md section 9 and 10
// last-updated: 2026-12-12
// last-model: claude-opus-5-5
// last-change: sessions, one entry per session (TCH-03); earlier: Codex internal sessions, Codex 30 min idle close, records older than the boot (ADR 0010 amendment 3); earlier: agy idle close after 3 min (ADR 0010 amendment 1); earlier: create (slice 1b.1)
// ---metadata---

import Foundation

public enum Aggregator {
    /// Mascot state of one record at `now`; nil when the record is stale and must be ignored.
    public static func state(of r: SessionRecord, now: Int64, timing: StatusTiming = .standard) -> MascotState? {
        if now - r.updatedAt > timing.staleMs { return nil }
        if r.updatedAt < timing.bootAtMs { return nil }
        // Codex internal agents (memory consolidation) run under ~/.codex and never send Stop or a session end (ADR 0010 amendment 3).
        if r.host == .codex, isCodexInternal(r.cwd) { return nil }
        if r.host == .codex, now - r.updatedAt > timing.codexIdleCloseMs { return nil }
        // agy sends no session end: idle or stopped for 3 min means the session is closed (ADR 0010 amendment 1).
        if r.host == .agy, r.phase != .working, now - r.updatedAt > timing.agyIdleCloseMs { return nil }
        switch r.phase {
        case .idle:
            return .ready
        case .working:
            return now - r.updatedAt > timing.stuckWorkingMs ? .ready : .working
        case .waiting:
            // A spawned child never asks the user directly.
            return r.child ? .working : .needsYou
        case .stopped:
            let age = now - r.phaseSince
            if age < timing.doneDelayMs { return .working }
            return age < timing.doneHoldMs ? .done : .ready
        }
    }

    /// True for a cwd inside a `.codex` folder (`~/.codex`, `~/.codex/memories`).
    public static func isCodexInternal(_ cwd: String) -> Bool {
        cwd.hasSuffix("/.codex") || cwd.contains("/.codex/")
    }

    /// One entry per live session (TCH-03); a spawned child only while its host has no other session.
    public static func sessions(_ records: [SessionRecord], now: Int64, timing: StatusTiming = .standard) -> [HostSummary] {
        let live = records.compactMap { r in state(of: r, now: now, timing: timing).map { (r, $0) } }
        let adults = Set(live.filter { !$0.0.child }.map(\.0.host))
        return live.filter { !$0.0.child || !adults.contains($0.0.host) }
            .map { HostSummary(host: $0.0.host, state: $0.1, count: 1, focus: $0.0) }
            .sorted { $0.key < $1.key }
    }

    public static func summarize(_ records: [SessionRecord], now: Int64, timing: StatusTiming = .standard) -> Snapshot {
        var byHost: [HostId: [(SessionRecord, MascotState)]] = [:]
        for r in records {
            guard let s = state(of: r, now: now, timing: timing) else { continue }
            byHost[r.host, default: []].append((r, s))
        }
        let hosts = HostId.allCases.compactMap { host -> HostSummary? in
            guard let live = byHost[host], !live.isEmpty else { return nil }
            let adults = live.filter { !$0.0.child }
            let pool = adults.isEmpty ? live : adults
            let top = pool.map(\.1).max() ?? .ready
            let focus = pool.filter { $0.1 == top }.max { $0.0.updatedAt < $1.0.updatedAt }!.0
            return HostSummary(host: host, state: top, count: live.count, focus: focus)
        }
        return Snapshot(hosts: hosts)
    }
}
