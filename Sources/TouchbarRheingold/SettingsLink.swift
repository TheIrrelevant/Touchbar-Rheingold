// ---metadata---
// @file Sources/TouchbarRheingold/SettingsLink.swift
// @description Connects settings.ini with the bar and the menu: creates the files at start, looks for changes once a second, hands new settings and icons to the bar and names what is wrong in the menu.
// @layer entry
// @depends TouchbarData (SettingsStore), TouchbarUI (BarView, ModelIcons, StatusMenu), BundleArt.swift, adr/0011-settings-ini.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-04)
// ---metadata---

import AppKit
import TouchbarCore
import TouchbarData
import TouchbarUI

final class SettingsLink {
    private let store = SettingsStore(shipped: BundleArt.shipped)
    private weak var bar: BarView?
    private weak var menu: StatusMenu?
    private var shown: [String] = []

    func start(bar: BarView, menu: StatusMenu) {
        self.bar = bar
        self.menu = menu
        store.createMissing()
        menu.onSettings = { [store] in NSWorkspace.shared.activateFileViewerSelecting([store.file]) }
        check()
    }

    func check() {
        guard let bar else { return }
        if let settings = store.changed() {
            bar.settings = settings
            bar.icons = ModelIcons(folders: [store.icons] + (BundleArt.shipped.map { [$0.appendingPathComponent("icons")] } ?? []))
        }
        let warnings = bar.settings.warnings + bar.icons.failed.sorted().map { "icon \($0) cannot be shown" }
        guard warnings != shown else { return }
        shown = warnings
        menu?.setWarnings(warnings)
    }
}
