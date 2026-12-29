// ---metadata---
// @file Tests/TouchbarCoreTests/HookSnippetTests.swift
// @description The printed hook entries (TCH-05): valid JSON, the binary path as one shell word, every event known to the decoder.
// @layer business
// @depends TouchbarCore (HookSnippet, HookEvent)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-05)
// ---metadata---

import Foundation
import Testing
@testable import TouchbarCore

struct HookSnippetTests {
    /// Every command in a snippet, with its event.
    private func commands(_ s: HookSnippet) throws -> [(event: String, command: String)] {
        let root = try #require(try JSONSerialization.jsonObject(with: Data(s.json.utf8)) as? [String: Any])
        let hooks = try #require(root["hooks"] as? [String: [[String: Any]]])
        return hooks.flatMap { event, entries in
            entries.flatMap { e in (e["hooks"] as? [[String: Any]] ?? [e]).compactMap { ($0["command"] as? String).map { (event, $0) } } }
        }
    }

    private func shellWords(_ command: String) throws -> [String] {
        let sh = Process(), out = Pipe()
        sh.executableURL = URL(fileURLWithPath: "/bin/sh")
        sh.arguments = ["-c", "printf '%s\\n' \(command)"]
        sh.standardOutput = out
        try sh.run()
        let data = out.fileHandleForReading.readDataToEndOfFile()
        sh.waitUntilExit()
        return String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init)
    }

    @Test("AC4: valid JSON and one quoted path per host", arguments: [
        "/Apps/Touchbar Rheingold.app/Contents/MacOS/TouchbarRheingold",
        #"/Apps/It's "$HOME" here/TouchbarRheingold"#,
    ])
    func onePathPerHost(binary: String) throws {
        let all = HookSnippet.all(binary: binary)
        #expect(all.map(\.host) == [.claude, .codex, .cursor])
        #expect(all.map(\.file) == ["~/.claude/settings.json", "~/.codex/hooks.json", "~/.cursor/hooks.json"])
        for s in all {
            let found = try commands(s)
            #expect(!found.isEmpty)
            #expect(Set(found.map(\.command)).count == 1)
            #expect(try shellWords(found[0].command) == [binary, "hook", s.host.rawValue])
        }
    }

    @Test("AC4: every event in a snippet changes a record")
    func eventsAreKnown() throws {
        for s in HookSnippet.all(binary: "/b") {
            for (event, _) in try commands(s) {
                let json = #"{"hook_event_name":"\#(event)","session_id":"s","tool_name":"T","notification_type":"permission_prompt"}"#
                #expect(HookEvent.decode(host: s.host.rawValue, Data(json.utf8)) != nil, "\(s.host.rawValue) \(event)")
            }
        }
    }
}
