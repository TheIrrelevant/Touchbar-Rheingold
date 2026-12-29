// ---metadata---
// @file Sources/TouchbarRheingold/main.swift
// @description Entry point: `hook <host>` records one hook event, `hooks` prints the entries that connect it (ADR 0012); `--quit` asks the running copy to quit; `--self-test [base]` prints a snapshot and exits without touching the Touch Bar; otherwise starts the menu bar app (no Dock icon).
// @layer entry
// @depends AppDelegate.swift, SelfTest.swift, HookCommand.swift, HooksLink.swift, Smoke.swift
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: --smoke (TCH-07); earlier: hooks command (TCH-05); earlier: hook command (TCH-05); earlier: --render (TCH-02)
// ---metadata---

import AppKit

let arguments = CommandLine.arguments

if arguments.dropFirst().first == "hook" {
    exit(HookCommand.run(arguments))
}

if arguments.dropFirst().first == "hooks" {
    exit(HooksLink.run(arguments))
}

if arguments.contains("--quit") {
    Lifecycle.postQuit()
    exit(0)
}

if arguments.contains("--self-test") {
    exit(SelfTest.run(arguments))
}

if arguments.contains("--render") {
    exit(RenderSheet.run(arguments))
}

let app = NSApplication.shared
let delegate = AppDelegate()
if arguments.contains("--smoke") { Smoke.arm(delegate) }
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
