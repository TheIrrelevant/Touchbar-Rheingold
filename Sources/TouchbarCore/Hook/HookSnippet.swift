// ---metadata---
// @file Sources/TouchbarCore/Hook/HookSnippet.swift
// @description The hook entries a user adds to Claude Code, Codex or Cursor so that they call this binary: the settings file of the program and the JSON for it. Text only, writes nothing.
// @layer business
// @depends Hook/HookEvent.swift, adr/0012-standalone-hook.md
// last-updated: 2026-12-31
// last-model: claude-opus-5-6
// last-change: Pi removed; earlier: create (TCH-05)
// ---metadata---

import Foundation

public struct HookSnippet: Equatable, Sendable {
    public let host: HostId
    /// Settings file of the program that takes the entries.
    public let file: String
    public let json: String
    public let note: String?

    public static func all(binary: String) -> [HookSnippet] { HookEvent.hosts.compactMap { make($0, binary: binary) } }

    public static func make(_ host: HostId, binary: String) -> HookSnippet? {
        let command = "\(quoted(binary)) hook \(host.rawValue)"
        switch host {
        case .claude:
            return HookSnippet(host: host, file: "~/.claude/settings.json", json: json(["hooks": claudeStyle(
                ["SessionStart", "UserPromptSubmit", "PreToolUse", "PostToolUse", "Notification", "Stop", "SessionEnd"], command
            )]), note: nil)
        case .codex:
            return HookSnippet(host: host, file: "~/.codex/hooks.json", json: json(["hooks": claudeStyle(
                ["SessionStart", "UserPromptSubmit", "PreToolUse", "PostToolUse", "PermissionRequest", "Stop", "SessionEnd"], command
            )]), note: "Codex asks once whether it may run them: /hooks")
        case .cursor:
            let events = ["sessionStart", "beforeSubmitPrompt", "preToolUse", "postToolUse", "stop", "sessionEnd"]
            let hooks = Dictionary(uniqueKeysWithValues: events.map { ($0, [["command": command]]) })
            return HookSnippet(host: host, file: "~/.cursor/hooks.json", json: json(["version": 1, "hooks": hooks]), note: nil)
        case .agy:
            return nil
        }
    }

    private static func claudeStyle(_ events: [String], _ command: String) -> [String: Any] {
        Dictionary(uniqueKeysWithValues: events.map { event in
            var entry: [String: Any] = ["hooks": [["type": "command", "command": command, "timeout": 5] as [String: Any]]]
            // The other notifications say nothing about the state.
            if event == "Notification" { entry["matcher"] = "permission_prompt" }
            return (event, [entry])
        })
    }

    /// One word for the shell, whatever the path holds.
    static func quoted(_ path: String) -> String { "'" + path.replacingOccurrences(of: "'", with: #"'\''"#) + "'" }

    private static func json(_ object: [String: Any]) -> String {
        let data = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        return data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }
}
