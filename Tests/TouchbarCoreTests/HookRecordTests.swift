// ---metadata---
// @file Tests/TouchbarCoreTests/HookRecordTests.swift
// @description Hook events to records (TCH-05): the shared contract fixtures come out of the events of the programs, what is ignored, and when a prompt starts the app.
// @layer business
// @depends TouchbarCore (HookEvent, HookRecord, ContractV1), contract/v1/fixtures
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-05)
// ---metadata---

import Foundation
import Testing
@testable import TouchbarCore

struct HookRecordTests {
    private static let fixtures = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("contract/v1/fixtures")

    private func fixture(_ name: String) throws -> NSDictionary {
        try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: Self.fixtures.appendingPathComponent(name))) as? NSDictionary)
    }

    private func written(_ r: SessionRecord?) throws -> NSDictionary {
        let data = try #require(r.flatMap(ContractV1.encode))
        return try #require(try JSONSerialization.jsonObject(with: data) as? NSDictionary)
    }

    /// Runs payloads of one program through the decoder and the rules, each at its own time.
    private func run(_ host: String, origin: Origin? = nil, _ events: [(Int64, String)]) throws -> SessionRecord? {
        var r: SessionRecord?
        for (now, json) in events {
            let e = try #require(HookEvent.decode(host: host, Data(json.utf8)))
            r = HookRecord.next(r, e, now: now) { origin }
        }
        return r
    }

    @Test("AC1: the shared fixtures come out of the events")
    func fixturesFromEvents() throws {
        let working = try run("claude", origin: Origin(bundleId: "com.todesktop.cursor", pids: [42, 7]), [
            (1000, #"{"hook_event_name":"UserPromptSubmit","session_id":"fixture-1","cwd":"/work/web-gateway","transcript_path":"/t/fixture-1.jsonl","prompt":"x"}"#),
            (2000, #"{"hook_event_name":"PreToolUse","session_id":"fixture-1","cwd":"/work/web-gateway","tool_name":"Edit"}"#),
        ])
        #expect(try written(working) == fixture("working.json"))

        let waiting = try run("codex", origin: Origin(bundleId: nil, pids: [99]), [
            (1000, #"{"hook_event_name":"UserPromptSubmit","session_id":"fixture-2","cwd":"/work/Rheingold"}"#),
            (2000, #"{"hook_event_name":"PreToolUse","session_id":"fixture-2","tool_name":"Bash"}"#),
            (3000, #"{"hook_event_name":"PermissionRequest","session_id":"fixture-2"}"#),
        ])
        #expect(try written(waiting) == fixture("waiting.json"))

        let cursor = try run("cursor", [
            (1000, #"{"hook_event_name":"beforeSubmitPrompt","conversation_id":"fixture-4","workspace_roots":["/work/Repo","/b"],"model":" grok-5-code "}"#),
            (4000, #"{"hook_event_name":"stop","conversation_id":"fixture-4"}"#),
        ])
        #expect(try written(cursor) == fixture("cursor-model.json"))
    }

    @Test("AC1: the child fixture comes out of the rules")
    func childFixture() throws {
        let prompt = HookEvent(host: .agy, session: "kid-fixture-3", change: .prompt, cwd: "/work")
        let first = HookRecord.next(nil, prompt, now: 1000, child: true) { nil }
        let stop = HookEvent(host: .agy, session: "kid-fixture-3", change: .stop)
        #expect(try written(HookRecord.next(first, stop, now: 5000) { nil }) == fixture("stopped-child.json"))
    }

    @Test("AC1: phases keep their start, a resumed session keeps its record, the origin is asked once")
    func transitions() throws {
        func e(_ c: HookChange) -> HookEvent { HookEvent(host: .claude, session: "s", change: c) }
        var asked = 0
        let origin: () -> Origin? = { asked += 1; return nil }
        var r = HookRecord.next(nil, e(.start), now: 10, origin: origin)
        #expect(r?.phase == .idle)
        #expect(r?.turnStartedAt == nil)
        r = HookRecord.next(r, e(.waiting), now: 20, origin: origin)
        r = HookRecord.next(r, e(.waiting), now: 30, origin: origin)
        #expect(r?.phaseSince == 20)
        r = HookRecord.next(r, e(.tool("Read")), now: 40, origin: origin)
        r = HookRecord.next(r, e(.start), now: 50, origin: origin)
        #expect(r?.phase == .working)
        #expect(r?.phaseSince == 40)
        #expect(r?.updatedAt == 50)
        #expect(asked == 1)
        #expect(HookRecord.next(r, e(.end), now: 60, origin: origin) == nil)
    }

    @Test("AC1: other notifications, foreign programs and broken input change nothing", arguments: [
        ("claude", #"{"hook_event_name":"Notification","notification_type":"idle_prompt","session_id":"s"}"#),
        ("claude", #"{"hook_event_name":"PreCompact","session_id":"s"}"#),
        ("claude", #"{"hook_event_name":"UserPromptSubmit"}"#),
        ("claude", #"{"hook_event_name":"UserPromptSubmit","session_id":"s","cursor_version":"3.1"}"#),
        ("codex", #"{"hook_event_name":"UserPromptSubmit","session_id":"s","cwd":"/Users/you/.codex/memories"}"#),
        ("vim", #"{"hook_event_name":"UserPromptSubmit","session_id":"s"}"#),
        ("claude", "not json"),
        ("claude", ""),
    ])
    func ignored(host: String, json: String) {
        #expect(HookEvent.decode(host: host, Data(json.utf8)) == nil)
    }

    @Test("AC1: the model of Claude stays with its transcript")
    func claudeModel() throws {
        let json = #"{"hook_event_name":"SessionStart","session_id":"s","model":"claude-opus-5-6"}"#
        #expect(try #require(HookEvent.decode(host: "claude", Data(json.utf8))).model == nil)
        #expect(try #require(HookEvent.decode(host: "codex", Data(json.utf8))).model == "claude-opus-5-6")
    }

    @Test("AC3: only a prompt starts the app, once")
    func startsApp() {
        #expect(HookRecord.startsApp(.prompt, running: false, lastStart: nil, now: 50_000))
        #expect(!HookRecord.startsApp(.prompt, running: true, lastStart: nil, now: 50_000))
        #expect(!HookRecord.startsApp(.prompt, running: false, lastStart: 45_000, now: 50_000))
        #expect(HookRecord.startsApp(.prompt, running: false, lastStart: 40_000, now: 50_000))
        for other: HookChange in [.start, .tool("Bash"), .waiting, .stop, .end] {
            #expect(!HookRecord.startsApp(other, running: false, lastStart: nil, now: 50_000))
        }
    }
}
