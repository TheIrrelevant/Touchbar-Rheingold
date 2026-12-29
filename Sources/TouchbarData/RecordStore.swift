// ---metadata---
// @file Sources/TouchbarData/RecordStore.swift
// @description Writes the state contract v1 folder for the hook command: one record per session, replaced atomically, removed at the session end; a new session clears the stale ones. Keeps the time of the last app start.
// @layer data
// @depends TouchbarCore (HookRecord, HookEvent, ContractV1, Aggregator), SessionDirectory.swift, adr/0012-standalone-hook.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-05)
// ---metadata---

import Foundation
import TouchbarCore

public struct RecordStore {
    private let dir: URL
    private let startMarker: URL
    private let files = FileManager.default

    public init(base: URL = SessionDirectory.defaultBase()) {
        dir = base.appendingPathComponent(ContractV1.sessionsPath)
        startMarker = base.appendingPathComponent(".started")
    }

    public func apply(_ event: HookEvent, now: Int64, bootAt: Int64 = 0, origin: () -> Origin?) {
        guard let name = HookRecord.fileName(event.host, event.session) else { return }
        let file = dir.appendingPathComponent(name)
        let prev = (try? Data(contentsOf: file)).flatMap(ContractV1.decode)
        guard let record = HookRecord.next(prev, event, now: now, origin: origin) else {
            try? files.removeItem(at: file)
            return
        }
        guard let data = ContractV1.encode(record) else { return }
        try? files.createDirectory(at: dir, withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
        if prev == nil { sweep(now: now, bootAt: bootAt) }
    }

    /// Removes records the bar no longer shows; what is no v1 record is left alone.
    private func sweep(now: Int64, bootAt: Int64) {
        for name in (try? files.contentsOfDirectory(atPath: dir.path)) ?? [] where name.hasSuffix(".json") {
            let file = dir.appendingPathComponent(name)
            guard let r = (try? Data(contentsOf: file)).flatMap(ContractV1.decode),
                  Aggregator.state(of: r, now: now, timing: .standard(bootAtMs: bootAt)) == nil else { continue }
            try? files.removeItem(at: file)
        }
    }

    /// Epoch ms of the last start of the app by a hook.
    public var lastStart: Int64? {
        (try? String(contentsOf: startMarker, encoding: .utf8)).flatMap { Int64($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
    }

    public func markStart(_ now: Int64) {
        try? files.createDirectory(at: startMarker.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? "\(now)\n".write(to: startMarker, atomically: true, encoding: .utf8)
    }
}
