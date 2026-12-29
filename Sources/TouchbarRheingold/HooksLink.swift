// ---metadata---
// @file Sources/TouchbarRheingold/HooksLink.swift
// @description Connecting the hooks by hand (ADR 0012): `TouchbarRheingold hooks [host]` prints the entries, the menu copies them, and the bar and the menu say when no hook ever wrote a record. Never edits the settings of a program.
// @layer entry
// @depends TouchbarCore (HookSnippet), TouchbarData (SessionDirectory), TouchbarUI (BarView, StatusMenu), adr/0012-standalone-hook.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-05)
// ---metadata---

import AppKit
import TouchbarCore
import TouchbarData
import TouchbarUI

final class HooksLink {
    private static var binary: String { Bundle.main.executablePath ?? CommandLine.arguments[0] }
    private let sessions = SessionDirectory()
    private weak var bar: BarView?
    private weak var menu: StatusMenu?

    func start(bar: BarView, menu: StatusMenu) {
        self.bar = bar
        self.menu = menu
        menu.addConnect(HookSnippet.all(binary: Self.binary).map { s in
            ("Copy entries for \(s.host.displayName) (\(s.file))", {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(s.json, forType: .string)
            })
        })
        check()
    }

    func check() {
        guard let bar, bar.connected != sessions.isConnected else { return }
        bar.connected = sessions.isConnected
        menu?.connected = bar.connected
    }

    /// `hooks` prints all programs with their files, `hooks <host>` only the JSON of one.
    static func run(_ args: [String]) -> Int32 {
        if args.count > 2 {
            guard let s = HostId(rawValue: args[2]).flatMap({ HookSnippet.make($0, binary: binary) }) else {
                print("hooks: one of \(HookEvent.hosts.map(\.rawValue).joined(separator: ", "))")
                return 2
            }
            print(s.json)
            return 0
        }
        print("Add these entries to the settings file of each program you use. Keep the hooks that are already there.")
        for s in HookSnippet.all(binary: binary) {
            print("\n\(s.host.displayName): \(s.file)\n\(s.json)")
            if let note = s.note { print(note) }
        }
        return 0
    }
}
