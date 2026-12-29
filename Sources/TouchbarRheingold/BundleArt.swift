// ---metadata---
// @file Sources/TouchbarRheingold/BundleArt.swift
// @description Loads the drawing data of the app bundle into the UI: the Warbler R, the shipped icons and settings; a missing file leaves the fallback of the UI.
// @layer entry
// @depends TouchbarCore (GlyphPath, ModelSettings), TouchbarUI (RTrayView, BarView, ModelIcons), scripts/bundle.sh
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-02; the loading was inside AppDelegate)
// ---metadata---

import Foundation
import TouchbarCore
import TouchbarUI

enum BundleArt {
    static func load(into bar: BarView) {
        if let data = json("r-glyph") { RTrayView.glyph = GlyphPath.decode(data) }
        guard let shipped else { return }
        bar.icons = ModelIcons(folders: [shipped.appendingPathComponent("icons")])
        let text = (try? String(contentsOf: shipped.appendingPathComponent("settings.default.ini"), encoding: .utf8)) ?? ""
        bar.settings = ModelSettings(defaults: text)
    }

    /// Folder with settings.default.ini and icons/.
    static var shipped: URL? { Bundle.main.resourceURL }

    private static func json(_ name: String) -> Data? {
        Bundle.main.url(forResource: name, withExtension: "json").flatMap { try? Data(contentsOf: $0) }
    }
}
