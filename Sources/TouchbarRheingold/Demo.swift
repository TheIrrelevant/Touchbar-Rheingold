// ---metadata---
// @file Sources/TouchbarRheingold/Demo.swift
// @description `TouchbarRheingold --demo [seconds]`: the real bar with five made-up sessions on five models, each one in the bar for a few seconds, then it quits; reads and writes no session file. The same sessions fill the first rows of --render. Made for the README pictures.
// @layer entry
// @depends TouchbarCore (SessionSource, HostDetails, SessionRecord)
// last-updated: 2026-12-31
// last-model: claude-opus-5-6
// last-change: Pi removed; earlier: create (TCH-04 AC5)
// ---metadata---

import Foundation
import TouchbarCore

final class Demo: SessionSource {
    struct Case {
        let host: HostId, model: String, folder: String, phase: Phase, effort: String
        let used: Int, window: Int, fiveHour: Double, weekly: Double
    }

    static let cases = [
        Case(host: .claude, model: "claude-opus-5-6", folder: "web-shop", phase: .working, effort: "high", used: 264_000, window: 1_000_000, fiveHour: 27, weekly: 33),
        Case(host: .codex, model: "gpt-6.3-astra", folder: "ios-app", phase: .waiting, effort: "medium", used: 91_000, window: 400_000, fiveHour: 64, weekly: 41),
        Case(host: .agy, model: "gemini-4-neon-high", folder: "data-pipeline", phase: .working, effort: "high", used: 512_000, window: 1_000_000, fiveHour: 12, weekly: 8),
        Case(host: .codex, model: "deepseek/deepseek-v4.1", folder: "api-server", phase: .working, effort: "low", used: 38_000, window: 128_000, fiveHour: 88, weekly: 71),
        Case(host: .cursor, model: "moonshotai/kimi-k2.7", folder: "docs-site", phase: .idle, effort: "medium", used: 140_000, window: 256_000, fiveHour: 45, weekly: 19),
    ]

    private let start = Clock.nowMs()

    /// Seconds each session stays in the bar; nil without --demo.
    static func pace(_ args: [String]) -> TimeInterval? {
        guard let i = args.firstIndex(of: "--demo") else { return nil }
        return i + 1 < args.count ? TimeInterval(args[i + 1]) ?? 3 : 3
    }

    static func key(_ i: Int) -> String { "\(cases[i].host.rawValue).demo\(i)" }

    func load() -> [SessionRecord] {
        Self.cases.enumerated().map { i, c in
            SessionRecord(host: c.host, session: "demo\(i)", cwd: "/demo/\(c.folder)", phase: c.phase, phaseSince: start,
                          turnStartedAt: nil, updatedAt: Clock.nowMs(), model: c.model)
        }
    }

    func watch(onChange: @escaping () -> Void) {}

    static func details(_ s: HostSummary) -> HostDetails? {
        guard let c = cases.first(where: { $0.host == s.host }) else { return nil }
        let now = Clock.nowMs()
        return HostDetails(model: c.model, effort: c.effort, contextUsed: c.used, contextWindow: c.window,
                           limits: [UsageWindow(minutes: 300, usedPercent: c.fiveHour, resetsAt: now + 7_830_000),
                                    UsageWindow(minutes: 10080, usedPercent: c.weekly, resetsAt: nil)],
                           readAt: now, branch: "main", startedAt: now - 5_400_000)
    }
}
