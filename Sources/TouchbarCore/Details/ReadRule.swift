// ---metadata---
// @file Sources/TouchbarCore/Details/ReadRule.swift
// @description When a host reader runs, pure: which slots need one for their model logo, and whether a session is read now (forced, or its record changed and the last read is old enough). ADR 0008 triggers.
// @layer business
// @depends Contract/SessionRecord.swift, adr/0008-level-2-host-readers.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-02; the rule was inside DetailsLoader)
// ---metadata---

import Foundation

public enum ReadRule {
    public static let debounceMs: Int64 = 5_000

    /// Claude always shows its mascot, so only another host without a model id in its record needs a read.
    public static func needsModel(_ r: SessionRecord) -> Bool {
        r.host != .claude && (r.model ?? "").isEmpty
    }

    /// `seen` = `updatedAt` of the record at the last read, `lastRead` = when that was.
    public static func shouldRead(force: Bool, updatedAt: Int64, seen: Int64?, lastRead: Int64?, now: Int64) -> Bool {
        if force { return true }
        guard seen != updatedAt else { return false }
        guard let last = lastRead else { return true }
        return now - last >= debounceMs
    }
}
