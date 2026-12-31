// ---metadata---
// @file Sources/TouchbarRheingold/Plugins.swift
// @description Static plugin lists of the app. HOST_READERS: one Level 2 reader per host (ADR 0008); removing a line (and its file in Data Readers/) leaves that host with the Level 1 details. Cursor's model comes from its hook payload via the record (rheingold ADR 0015 amendment 1).
// @layer entry
// @depends TouchbarCore (HostReader), TouchbarData (ClaudeReader, CodexReader, CursorReader, AgyReader), adr/0008-level-2-host-readers.md
// last-updated: 2026-12-31
// last-model: claude-opus-5-6
// last-change: Pi removed; earlier: agy reader line (ADR 0010); earlier: cursor reader line (slice L2b)
// ---metadata---

import TouchbarCore
import TouchbarData

func makeHostReaders() -> [HostReader] {
    [
        ClaudeReader(), // plugin:claude
        CodexReader(), // plugin:codex
        CursorReader(), // plugin:cursor
        AgyReader(), // plugin:agy
    ]
}
