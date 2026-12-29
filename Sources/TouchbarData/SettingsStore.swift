// ---metadata---
// @file Sources/TouchbarData/SettingsStore.swift
// @description settings.ini and the icons folder of the user in ~/.rheingold/touchbar: created once from the files of the app bundle, never overwritten, and read again when a file changed (looked up by path, since editors replace files on saving).
// @layer data
// @depends Foundation, TouchbarCore (ModelSettings), SessionDirectory.swift (base folder), adr/0011-settings-ini.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-04)
// ---metadata---

import Foundation
import TouchbarCore

public final class SettingsStore {
    public let file: URL
    public let icons: URL
    private let shipped: URL?
    private var seen: [String] = []

    /// `shipped` = folder with settings.default.ini and icons/ (the Resources of the bundle).
    public init(base: URL = SessionDirectory.defaultBase(), shipped: URL?) {
        file = base.appendingPathComponent("settings.ini")
        icons = base.appendingPathComponent("icons")
        self.shipped = shipped
    }

    public func createMissing() {
        guard let shipped else { return }
        let fm = FileManager.default
        try? fm.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        // copyItem fails when the target exists, so a file of the user is never overwritten.
        try? fm.copyItem(at: shipped.appendingPathComponent("settings.default.ini"), to: file)
        try? fm.copyItem(at: shipped.appendingPathComponent("icons"), to: icons)
    }

    /// The settings when something changed since the last call, else nil.
    public func changed() -> ModelSettings? {
        let now = [file, icons].map(stamp)
        guard now != seen else { return nil }
        seen = now
        return ModelSettings(user: text(file), defaults: shipped.map { text($0.appendingPathComponent("settings.default.ini")) } ?? "")
    }

    private func text(_ url: URL) -> String { (try? String(contentsOf: url, encoding: .utf8)) ?? "" }

    /// Time and size; for the folder those of its files too, so a replaced icon counts.
    private func stamp(_ url: URL) -> String {
        let fm = FileManager.default
        func one(_ path: String) -> String {
            guard let a = try? fm.attributesOfItem(atPath: path) else { return "-" }
            return "\((a[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0) \(a[.size] ?? 0)"
        }
        let inside = (try? fm.contentsOfDirectory(atPath: url.path)) ?? []
        return ([one(url.path)] + inside.sorted().map { $0 + one(url.path + "/" + $0) }).joined(separator: "|")
    }
}
