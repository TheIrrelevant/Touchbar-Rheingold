// ---metadata---
// @file Sources/TouchbarCore/Hook/HookEvent.swift
// @description One hook event of an agent program (Claude Code, Codex, Cursor) as the record writer sees it: which session, what changed, folder, transcript path and model. Reads named fields only, never the text of a conversation.
// @layer business
// @depends Contract/SessionRecord.swift, Status/Aggregator.swift (Codex internal sessions), adr/0012-standalone-hook.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-05)
// ---metadata---

import Foundation

/// What an event does to the record of its session.
public enum HookChange: Equatable, Sendable {
    case start, prompt, waiting, stop, end
    case tool(String)
}

public struct HookEvent: Equatable, Sendable {
    /// Programs with a hook command of their own; the others stay with their own writers.
    public static let hosts: [HostId] = [.claude, .codex, .cursor]

    public var host: HostId
    public var session: String
    public var change: HookChange
    public var cwd: String?
    public var transcript: String?
    public var model: String?

    public init(host: HostId, session: String, change: HookChange, cwd: String? = nil, transcript: String? = nil, model: String? = nil) {
        self.host = host
        self.session = session
        self.change = change
        self.cwd = cwd
        self.transcript = transcript
        self.model = model
    }

    /// nil = nothing to record: unknown host or event, no session, broken input.
    public static func decode(host name: String, _ data: Data) -> HookEvent? {
        guard let host = HostId(rawValue: name), hosts.contains(host),
              let raw = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        else { return nil }
        func text(_ key: String) -> String? { (raw[key] as? String).flatMap { $0.isEmpty ? nil : $0 } }
        // Cursor can load the hooks of Claude Code too; its own hook already records that session.
        if host == .claude, raw["cursor_version"] != nil { return nil }
        guard let event = text("hook_event_name"), let change = change(event, tool: text("tool_name"), kind: text("notification_type")),
              let session = text("session_id") ?? text("conversation_id")
        else { return nil }
        let cwd = text("cwd") ?? (raw["workspace_roots"] as? [String])?.first
        if host == .codex, let cwd, Aggregator.isCodexInternal(cwd) { return nil }
        // Claude Code names the model at the start only, and it can change later: its transcript knows better.
        return HookEvent(host: host, session: session, change: change, cwd: cwd, transcript: text("transcript_path"),
                         model: host == .claude ? nil : text("model"))
    }

    private static func change(_ event: String, tool: String?, kind: String?) -> HookChange? {
        switch event.lowercased() {
        case "sessionstart": return .start
        case "userpromptsubmit", "beforesubmitprompt": return .prompt
        case "pretooluse", "posttooluse", "posttoolusefailure": return .tool(tool ?? "")
        case "permissionrequest": return .waiting
        case "notification": return kind == "permission_prompt" ? .waiting : nil
        case "stop": return .stop
        case "sessionend": return .end
        default: return nil
        }
    }
}
