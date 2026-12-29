// ---metadata---
// @file Sources/TouchbarData/Readers/AgyReader.swift
// @description Antigravity (agy) reader (ADR 0010 section 3): finds the conversation transcript (record path, the sibling transcript.jsonl preferred; else ~/.gemini/antigravity[-cli|-ide]/brain/<id>/.system_generated/logs/), takes model and context (input_tokens + cache_read_tokens) from the last PLANNER_RESPONSE line, the start from the first created_at, and the plan usage of the model's group from the rheingold snapshot. Ids and numbers only.
// @layer data
// @depends Foundation, TouchbarCore (HostReader, HostDetails, AgyModel), TailFile.swift, LogHead.swift, AgyUsageSnapshot.swift
// last-updated: 2026-12-10
// last-model: claude-opus-5-5
// last-change: create (agy host step 05)
// ---metadata---

import Foundation
import TouchbarCore

public final class AgyReader: HostReader {
    public let host = HostId.agy

    struct State: Equatable {
        var model: String?
        var used: Int?
    }

    private static let products = ["antigravity", "antigravity-cli", "antigravity-ide"]
    private let gemini: URL
    private let usageURL: URL
    private let tail = TailFile()
    private let now: () -> Int64
    private var states: [String: State] = [:]
    private var started: [String: Int64] = [:]

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser,
                base: URL = SessionDirectory.defaultBase(),
                now: @escaping () -> Int64 = { Int64(Date().timeIntervalSince1970 * 1000) }) {
        gemini = home.appendingPathComponent(".gemini")
        usageURL = AgyUsageSnapshot.defaultURL(base: base)
        self.now = now
    }

    public func details(for record: SessionRecord) -> HostDetails? {
        var s = State()
        var start: Int64?
        if let path = locate(record) {
            s = states[path] ?? State()
            LogHead.lines(tail, path, reset: { s = State() }, apply: { Self.apply($0, to: &s) },
                          done: { s.model != nil && s.used != nil })
            states[path] = s
            if started[path] == nil { started[path] = Self.firstCreatedAt(path) }
            start = started[path]
        }
        let id = s.model ?? record.model
        let usage = AgyUsageSnapshot.read(usageURL, group: AgyModel.usageGroup(id))
        guard id != nil || s.used != nil || usage != nil else { return nil }
        let parts = id.map(AgyModel.split)
        return HostDetails(model: parts?.base, effort: parts?.effort, contextUsed: s.used, contextWindow: nil,
                           limits: usage?.limits ?? [], limitsAt: usage?.at, readAt: now(), startedAt: start)
    }

    static func apply(_ lines: [Data], to s: inout State) {
        for line in lines where line.range(of: Data("\"PLANNER_RESPONSE\"".utf8)) != nil {
            guard let o = LogHead.json(line), o["type"] as? String == "PLANNER_RESPONSE" else { continue }
            if let m = o["model"] as? String, !m.isEmpty { s.model = m }
            // The two counts are disjoint (measured 2026-12-10): the window holds both.
            if let input = LogHead.int(o["input_tokens"]), let cached = LogHead.int(o["cache_read_tokens"]) {
                s.used = input + cached
            }
        }
    }

    /// Epoch ms of the first line's "created_at".
    static func firstCreatedAt(_ path: String) -> Int64? {
        guard let h = FileHandle(forReadingAtPath: path) else { return nil }
        defer { try? h.close() }
        let head = (try? h.read(upToCount: 64 * 1024)) ?? Data()
        for line in head.split(separator: 0x0A) {
            if let ts = LogHead.json(Data(line))?["created_at"] as? String, let ms = LogHead.epochMs(ts) { return ms }
        }
        return nil
    }

    /// The smaller transcript.jsonl beside the record's path, the record's path, then the brain folders by session id.
    private func locate(_ r: SessionRecord) -> String? {
        let fm = FileManager.default
        var candidates: [String] = []
        if let t = r.transcript {
            if t.hasSuffix("transcript_full.jsonl") {
                candidates.append(String(t.dropLast("transcript_full.jsonl".count)) + "transcript.jsonl")
            }
            candidates.append(t)
        }
        // Session ids become path parts only when they are plain ids.
        if !r.session.isEmpty, r.session.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" }) {
            for p in Self.products {
                candidates.append(gemini.appendingPathComponent("\(p)/brain/\(r.session)/.system_generated/logs/transcript.jsonl").path)
            }
        }
        return candidates.first { fm.fileExists(atPath: $0) }
    }
}
