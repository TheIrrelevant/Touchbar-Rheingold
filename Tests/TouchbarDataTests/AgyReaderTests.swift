// ---metadata---
// @file Tests/TouchbarDataTests/AgyReaderTests.swift
// @description agy reader over hand-written files in a temp home (ADR 0010): sibling transcript.jsonl preferred, model and effort from the last PLANNER_RESPONSE, context = input + cache read, start from the first created_at, plan usage of the model's group from the snapshot, details without a transcript, the snapshot parser.
// @layer data
// @depends TouchbarData (AgyReader, AgyUsageSnapshot)
// last-updated: 2026-12-10
// last-model: claude-opus-5-5
// last-change: create (agy host step 05)
// ---metadata---

import Foundation
import Testing
import TouchbarCore
@testable import TouchbarData

struct AgyReaderTests {
    private let usage = """
    {"v":1,"at":5000,"groups":[
     {"id":"gemini","name":"Gemini Models","windows":[{"minutes":300,"usedPercent":21,"resetsAt":9000},{"minutes":10080,"usedPercent":7,"resetsAt":null}]},
     {"id":"3p","name":"Claude and GPT models","windows":[{"minutes":300,"usedPercent":0,"resetsAt":null}]}]}
    """

    private let transcript = """
    {"step_index":0,"source":"SYSTEM","type":"SYSTEM_MESSAGE","status":"DONE","created_at":"2026-12-10T10:00:00Z","content":"x"}
    {"step_index":1,"source":"MODEL","type":"PLANNER_RESPONSE","status":"DONE","created_at":"2026-12-10T10:00:05Z","model":"gemini-4-carbon-medium","input_tokens":900,"cache_read_tokens":0,"output_tokens":10}
    {"step_index":2,"source":"MODEL","type":"GENERIC","status":"DONE","created_at":"2026-12-10T10:00:09Z","content":"y"}
    {"step_index":3,"source":"MODEL","type":"PLANNER_RESPONSE","status":"DONE","created_at":"2026-12-10T10:00:12Z","model":"gemini-4-carbon-medium","input_tokens":300,"cache_read_tokens":1200,"output_tokens":40}

    """

    /// Temp home with .gemini/antigravity/brain/<id>/.system_generated/logs/ and a touchbar base with the usage snapshot.
    private func setup(id: String = "conv-1") throws -> (home: URL, base: URL, logs: URL) {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let logs = root.appendingPathComponent("home/.gemini/antigravity/brain/\(id)/.system_generated/logs")
        try fm.createDirectory(at: logs, withIntermediateDirectories: true)
        try transcript.write(to: logs.appendingPathComponent("transcript.jsonl"), atomically: true, encoding: .utf8)
        let base = root.appendingPathComponent("touchbar")
        try fm.createDirectory(at: base.appendingPathComponent("v1/usage"), withIntermediateDirectories: true)
        try usage.write(to: base.appendingPathComponent("v1/usage/agy.json"), atomically: true, encoding: .utf8)
        return (root.appendingPathComponent("home"), base, logs)
    }

    private func record(_ session: String, transcript: String? = nil, model: String? = nil) -> SessionRecord {
        var r = SessionRecord(host: .agy, session: session, cwd: "/work/Repo", phase: .working, phaseSince: 0, turnStartedAt: nil, updatedAt: 0)
        r.transcript = transcript
        r.model = model
        return r
    }

    @Test func detailsFromTheSiblingTranscript() throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.home.deletingLastPathComponent()) }
        // The record points at transcript_full.jsonl (absent here); the sibling transcript.jsonl is read.
        let full = s.logs.appendingPathComponent("transcript_full.jsonl").path
        let d = try #require(AgyReader(home: s.home, base: s.base, now: { 7 }).details(for: record("conv-1", transcript: full)))
        #expect(d.model == "gemini-4-carbon")
        #expect(d.effort == "medium")
        #expect(d.contextUsed == 1500)
        #expect(d.contextWindow == nil)
        #expect(d.startedAt == LogHead.epochMs("2026-12-10T10:00:00Z"))
        #expect(d.limits.map(\.minutes) == [300, 10080])
        #expect(d.limits.first?.resetsAt == 9000)
        #expect(d.limitsAt == 5000)
    }

    @Test func foundBySessionIdAndClaudeUsesItsGroup() throws {
        let s = try setup(id: "conv-2")
        defer { try? FileManager.default.removeItem(at: s.home.deletingLastPathComponent()) }
        let reader = AgyReader(home: s.home, base: s.base, now: { 7 })
        #expect(reader.details(for: record("conv-2"))?.contextUsed == 1500)
        // No transcript: the record's model and the plan usage still show.
        let d = try #require(reader.details(for: record("none", model: "claude-sonnet-5-5")))
        #expect(d.model == "claude-sonnet-5-5")
        #expect(d.contextUsed == nil)
        #expect(d.limits.map(\.minutes) == [300])
        // Ids with path characters are never used as folder names.
        #expect(reader.details(for: record("../conv-2"))?.contextUsed == nil)
    }

    @Test func snapshotParser() {
        #expect(AgyUsageSnapshot.parse(Data(usage.utf8), group: "gemini")?.limits.count == 2)
        #expect(AgyUsageSnapshot.parse(Data(usage.utf8), group: "other") == nil)
        #expect(AgyUsageSnapshot.parse(Data(#"{"v":2,"groups":[]}"#.utf8), group: "gemini") == nil)
        #expect(AgyUsageSnapshot.parse(Data("x".utf8), group: "gemini") == nil)
    }
}
