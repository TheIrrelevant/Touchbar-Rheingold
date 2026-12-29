// ---metadata---
// @file Tests/TouchbarDataTests/RecordStoreTests.swift
// @description The record folder of the hook command (TCH-05): written and removed per session, no text of the conversation, safe file names, stale records cleared.
// @layer data
// @depends TouchbarData (RecordStore, SessionDirectory), TouchbarCore (HookEvent)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-05)
// ---metadata---

import Foundation
import Testing
import TouchbarCore
@testable import TouchbarData

struct RecordStoreTests {
    private let base = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

    private func names() -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: base.appendingPathComponent(ContractV1.sessionsPath).path)) ?? []).sorted()
    }

    private func send(_ json: String, host: String = "claude", now: Int64 = 1000) throws {
        let e = try #require(HookEvent.decode(host: host, Data(json.utf8)))
        RecordStore(base: base).apply(e, now: now) { nil }
    }

    @Test("AC2: written, removed, nothing of the text kept")
    func writtenAndRemoved() throws {
        defer { try? FileManager.default.removeItem(at: base) }
        try send(#"{"hook_event_name":"UserPromptSubmit","session_id":"s1","cwd":"/w","prompt":"secret"}"#)
        #expect(names() == ["claude.s1.json"])
        let file = base.appendingPathComponent(ContractV1.sessionsPath).appendingPathComponent("claude.s1.json")
        #expect(try !String(contentsOf: file, encoding: .utf8).contains("secret"))
        #expect(SessionDirectory(base: base).load().first?.phase == .working)
        try send(#"{"hook_event_name":"SessionEnd","session_id":"s1"}"#, now: 2000)
        #expect(names().isEmpty)
    }

    @Test("AC2: a session id never leaves the folder")
    func safeNames() throws {
        defer { try? FileManager.default.removeItem(at: base) }
        try send(#"{"hook_event_name":"UserPromptSubmit","session_id":"../x/"}"#)
        try send(#"{"hook_event_name":"UserPromptSubmit","session_id":"///"}"#)
        try send(#"{"hook_event_name":"UserPromptSubmit","session_id":"unknown"}"#)
        #expect(names() == ["claude.x.json"])
        #expect(try FileManager.default.contentsOfDirectory(atPath: base.path) == ["v1"])
    }

    @Test("AC2: a new session clears stale records and leaves foreign files")
    func sweep() throws {
        defer { try? FileManager.default.removeItem(at: base) }
        let later: Int64 = 13 * 3_600_000
        try send(#"{"hook_event_name":"UserPromptSubmit","session_id":"old"}"#)
        let foreign = base.appendingPathComponent(ContractV1.sessionsPath).appendingPathComponent("next.json")
        try #"{"v":2}"#.write(to: foreign, atomically: true, encoding: .utf8)
        try send(#"{"hook_event_name":"UserPromptSubmit","session_id":"new"}"#, now: later)
        #expect(names() == ["claude.new.json", "next.json"])
    }

    @Test("AC5: not connected until the first record")
    func connected() throws {
        defer { try? FileManager.default.removeItem(at: base) }
        let sessions = SessionDirectory(base: base)
        #expect(!sessions.isConnected)
        RecordStore(base: base).markStart(1)
        #expect(!sessions.isConnected)
        try send(#"{"hook_event_name":"UserPromptSubmit","session_id":"s1"}"#)
        #expect(sessions.isConnected)
        try send(#"{"hook_event_name":"SessionEnd","session_id":"s1"}"#)
        #expect(sessions.load().isEmpty)
        #expect(sessions.isConnected)
    }

    @Test("AC3: the time of the last start is kept")
    func startMarker() {
        defer { try? FileManager.default.removeItem(at: base) }
        let store = RecordStore(base: base)
        #expect(store.lastStart == nil)
        store.markStart(77)
        #expect(store.lastStart == 77)
    }
}
