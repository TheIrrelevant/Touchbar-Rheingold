// ---metadata---
// @file Sources/TouchbarRheingold/Smoke.swift
// @description `TouchbarRheingold --smoke`: the whole app without the Touch Bar for a moment, then one line about what the bar would show, and the end. For scripts/smoke-test.sh.
// @layer entry
// @depends AppDelegate.swift, TouchbarPlatform (PrivateTouchBar.isOff), ARCHITECTURE.md section 14
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-07)
// ---metadata---

import AppKit
import TouchbarPlatform

enum Smoke {
    /// Call before the app runs; ends it after one tick of its timers.
    static func arm(_ delegate: AppDelegate) {
        PrivateTouchBar.isOff = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            let (connected, keys) = delegate.summary
            print("\(connected ? "connected" : "not connected"): \(keys.isEmpty ? "none" : keys.joined(separator: ", "))")
            NSApp.terminate(nil)
        }
    }
}
