// ---metadata---
// @file Sources/TouchbarRheingold/HookCommand.swift
// @description `TouchbarRheingold hook <host>`: reads one hook event from stdin, updates the record of its session and starts the app on a prompt. Prints nothing and ends with 0 on any input, so it never stops an agent.
// @layer entry
// @depends TouchbarCore (HookEvent, HookRecord), TouchbarData (RecordStore), TouchbarPlatform (HookProcess, BootClock), Lifecycle.swift, adr/0012-standalone-hook.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-05)
// ---metadata---

import Foundation
import TouchbarCore
import TouchbarData
import TouchbarPlatform

enum HookCommand {
    static func run(_ args: [String]) -> Int32 {
        // Started by hand in a terminal there is no event to wait for.
        guard args.count > 2, isatty(STDIN_FILENO) == 0,
              let data = try? FileHandle.standardInput.readToEnd(),
              let event = HookEvent.decode(host: args[2], data)
        else { return 0 }
        let store = RecordStore(), now = Clock.nowMs()
        store.apply(event, now: now, bootAt: BootClock.epochMs()) {
            let o = HookProcess.origin()
            return Origin(bundleId: o.bundleId, pids: o.pids)
        }
        let running = Lifecycle.readPid().map(HookProcess.isApp) ?? false
        if HookRecord.startsApp(event.change, running: running, lastStart: store.lastStart, now: now), HookProcess.startApp() {
            store.markStart(now)
        }
        return 0
    }
}
