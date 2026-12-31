// ---metadata---
// @file Sources/TouchbarRheingold/RenderSheet.swift
// @description `TouchbarRheingold --render <file.png>`: draws the real BarView into a picture without a Touch Bar, one row per case (each state, other sessions as keys, every model family), to check the drawing.
// @layer entry
// @depends TouchbarCore, TouchbarUI (BarView), BundleArt.swift
// last-updated: 2026-12-31
// last-model: claude-opus-5-6
// last-change: Pi removed; earlier: empty bar rows (TCH-05); earlier: cases of the session row (TCH-03)
// ---metadata---

import AppKit
import TouchbarCore
import TouchbarUI

enum RenderSheet {
    static func run(_ args: [String]) -> Int32 {
        guard let i = args.firstIndex(of: "--render"), i + 1 < args.count else { return 2 }
        let families: [(HostId, String?)] = [
            (.codex, "gpt-6.3-astra"), (.agy, "gemini-4-neon-high"), (.codex, "deepseek/deepseek-v4.1"), (.codex, "nvidia/nemotron-3-ultra:free"),
            (.codex, "moonshotai/kimi-k2.7"), (.cursor, "composer-2.5"), (.cursor, "grok-4.7"), (.codex, "google/gemma-4"), (.codex, "qwen/qwen-4"),
            (.codex, "z-ai/glm-5"), (.codex, "mistralai/devstral"), (.codex, "meta-llama/llama-4"), (.codex, "minimax/minimax-m3"), (.codex, nil),
        ]
        let claude = "claude-opus-5-6"
        let states: [MascotState] = [.ready, .working, .needsYou, .done]
        // First of a row = shown session, the others = keys.
        var rows = states.map { [session(.claude, claude, $0)] }
        rows.append([session(.claude, claude, .working), session(.claude, claude, .ready)])
        rows.append([session(.claude, claude, .working), session(.claude, claude, .needsYou), session(.claude, claude, .working)])
        rows.append([session(.codex, "gpt-6.3-astra", .working), session(.claude, claude, .needsYou), session(.agy, "gemini-4-neon-high", .working)])
        rows.append([session(.claude, claude, .working)] + families.prefix(5).map { session($0.0, $0.1, .working) })
        rows.append([session(.claude, claude, .working)] + families.suffix(6).map { session($0.0, $0.1, .ready) })
        rows += families.map { [session($0.0, $0.1, .working)] }
        rows += [[], []] // last two: hooks not connected, no sessions
        let w = Int(BarView.width) * 2, h = 68
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h * rows.count, bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: rep) else { return 1 }
        NSGraphicsContext.current = context
        NSColor.black.setFill()
        NSRect(x: 0, y: 0, width: w, height: h * rows.count).fill()
        for (n, sessions) in rows.enumerated() {
            let bar = BarView()
            BundleArt.load(into: bar)
            var row = SessionRow()
            bar.connected = n != rows.count - 2
            row.update(Array(sessions.prefix(1)))
            row.update(sessions)
            if sessions.count > 1, let other = row.keys.first, row.shown?.key != sessions[0].key {
                row.select(row.keys.first { $0.key == sessions[0].key }?.key ?? other.key)
            }
            bar.row = row
            bar.detailsFor = { details($0) }
            bar.clock = (1, 60_000)
            context.cgContext.saveGState()
            context.cgContext.translateBy(x: 0, y: CGFloat(h * (rows.count - 1 - n) + 4))
            context.cgContext.scaleBy(x: 2, y: 2)
            bar.draw(bar.bounds)
            context.cgContext.restoreGState()
        }
        context.flushGraphics()
        guard let png = rep.representation(using: .png, properties: [:]) else { return 1 }
        do { try png.write(to: URL(fileURLWithPath: args[i + 1])) } catch { print("\(error)"); return 1 }
        return 0
    }

    private static var next = 0

    private static func session(_ host: HostId, _ model: String?, _ state: MascotState) -> HostSummary {
        next += 1
        let r = SessionRecord(host: host, session: "s\(next)", cwd: "/w/web-shop", phase: .working, phaseSince: 0,
                              turnStartedAt: nil, updatedAt: 0, model: model)
        return HostSummary(host: host, state: state, count: 1, focus: r)
    }

    private static func details(_ s: HostSummary) -> HostDetails {
        HostDetails(model: s.focus.model, effort: "high", contextUsed: 306_671, contextWindow: 1_000_000,
                    limits: [UsageWindow(minutes: 300, usedPercent: 64, resetsAt: 7_860_000), UsageWindow(minutes: 10080, usedPercent: 33, resetsAt: nil)],
                    readAt: 0, branch: "main", startedAt: 0)
    }
}
