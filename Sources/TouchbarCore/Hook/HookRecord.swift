// ---metadata---
// @file Sources/TouchbarCore/Hook/HookRecord.swift
// @description Pure writer rules of the state contract v1: the record after one hook event, the file name of a session, and when a prompt starts the app. Same transitions as the rheingold writer.
// @layer business
// @depends Hook/HookEvent.swift, Contract/SessionRecord.swift, adr/0002-state-contract-v1.md, adr/0012-standalone-hook.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-05)
// ---metadata---

import Foundation

public enum HookRecord {
    /// The record after `event`; nil at the end of the session (the record goes).
    /// `origin` is asked only for a new record, it walks processes.
    public static func next(_ prev: SessionRecord?, _ event: HookEvent, now: Int64, child: Bool = false, origin: () -> Origin?) -> SessionRecord? {
        var r = prev ?? SessionRecord(host: event.host, session: event.session, cwd: "", phase: .idle, phaseSince: now,
                                      turnStartedAt: nil, updatedAt: now, child: child, origin: origin())
        r.updatedAt = now
        // A start (resume, compact) never overwrites a live record.
        if event.change == .start, prev != nil { return r }
        r.cwd = event.cwd ?? r.cwd
        r.transcript = event.transcript ?? r.transcript
        if let model = event.model?.trimmingCharacters(in: .whitespacesAndNewlines).prefix(128), !model.isEmpty { r.model = String(model) }
        func enter(_ phase: Phase) {
            if prev?.phase != phase { r.phaseSince = now }
            r.phase = phase
        }
        switch event.change {
        case .start:
            break
        case .prompt:
            r.phase = .working
            r.phaseSince = now
            r.turnStartedAt = now
            r.tool = nil
        case .tool(let name):
            enter(.working)
            r.turnStartedAt = r.turnStartedAt ?? now
            if !name.isEmpty { r.tool = name }
        case .waiting:
            enter(.waiting)
        case .stop:
            enter(.stopped)
        case .end:
            return nil
        }
        return r
    }

    /// `<host>.<session>.json` with safe characters only; nil when nothing is left of the session id.
    public static func fileName(_ host: HostId, _ session: String) -> String? {
        let id = session.unicodeScalars.filter { $0.isASCII && (CharacterSet.alphanumerics.contains($0) || $0 == "-" || $0 == "_") }.prefix(96)
        return id.isEmpty || session == "unknown" ? nil : "\(host.rawValue).\(String(String.UnicodeScalarView(id))).json"
    }

    /// Time a started app gets to write its pid file before another prompt starts it again.
    public static let startGapMs: Int64 = 10_000

    /// Only a prompt starts the app, and only when none is running or on its way.
    public static func startsApp(_ change: HookChange, running: Bool, lastStart: Int64?, now: Int64) -> Bool {
        change == .prompt && !running && lastStart.map { now - $0 >= startGapMs } ?? true
    }
}
