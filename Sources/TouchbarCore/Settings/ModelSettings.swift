// ---metadata---
// @file Sources/TouchbarCore/Settings/ModelSettings.swift
// @description settings.ini as the bar uses it, pure: icon, name, colour and info items for a model id. The file of the user lies over the shipped defaults, key by key, so a missing or broken line falls back; what is not understood is named in `warnings`.
// @layer business
// @depends IniFile.swift, Details/InfoItem.swift, Details/ModelFamily.swift, adr/0011-settings-ini.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-04)
// ---metadata---

import Foundation

/// What the bar shows for one model.
public struct ModelLook: Equatable, Sendable {
    /// Replaces the name made from the model id.
    public var name: String?
    /// File in the icon folder, or "mascot"; nil = no icon.
    public var icon: String?
    /// "#RRGGBB" for one-colour SVGs.
    public var color: String?
    public var items: [InfoItem]
}

public struct ModelSettings: Equatable, Sendable {
    public static let mascot = "mascot"
    public static let maxItems = 7

    private struct Rule: Equatable, Sendable {
        var id: String
        /// Each entry is a set of words that must all start a word of the model id.
        var match: [[String]] = []
        var name: String?
        var icon: String?
        var color: String?
        var items: [InfoItem]?
        /// Passive words, for a section that only says what to hide.
        var hidden: [InfoItem] = []
    }

    /// Rules of the user first, then the shipped ones that the user does not have.
    private var rules: [Rule] = []
    public private(set) var warnings: [String] = []

    public init(user: String = "", defaults: String = "") {
        let shipped = Self.rules(IniFile(defaults)).rules
        let own = Self.rules(IniFile(user))
        warnings = own.warnings.sorted { $0.line < $1.line }.map { "line \($0.line): \($0.text)" }
        rules = own.rules.map { mine in
            guard let base = shipped.first(where: { $0.id == mine.id }) else { return mine }
            var r = mine
            if r.match.isEmpty { r.match = base.match }
            r.name = r.name ?? base.name
            r.icon = r.icon ?? base.icon
            r.color = r.color ?? base.color
            r.items = r.items ?? base.items?.filter { !mine.hidden.contains($0) }
            return r
        } + shipped.filter { base in !own.rules.contains { $0.id == base.id } }
        for r in own.rules where r.match.isEmpty && r.id != "default" && ModelFamily(rawValue: r.id) == nil {
            warnings.append("[\(r.id)] needs a match line")
        }
    }

    /// The first rule whose `match` fits, else the one named like the family of the model, over [default].
    /// `family` stands in for a session without a model id (Claude Code).
    public func look(for model: String?, family fallback: ModelFamily? = nil) -> ModelLook {
        let words = Self.words(model ?? "")
        let family = ModelFamily.of(model) ?? fallback
        let base = rules.first { $0.id == "default" }
        let rule = rules.first { r in r.match.contains { set in set.allSatisfy { w in words.contains { $0.hasPrefix(w) } } } }
            ?? rules.first { $0.match.isEmpty && $0.id == family?.rawValue }
        return ModelLook(name: rule?.name, icon: rule?.icon ?? base?.icon, color: rule?.color ?? base?.color,
                         items: rule?.items ?? (base?.items ?? InfoItem.standard).filter { !(rule?.hidden.contains($0) ?? false) })
    }

    private static func words(_ s: String) -> [String] {
        s.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    private static func rules(_ file: IniFile) -> (rules: [Rule], warnings: [IniFile.Warning]) {
        var warnings = file.warnings
        let rules = file.sections.map { section -> Rule in
            var r = Rule(id: section.name)
            for (key, entry) in section.entries.sorted(by: { $0.value.line < $1.value.line }) {
                let text = entry.value.isEmpty ? nil : entry.value
                switch key {
                case "match": r.match = entry.value.split(separator: ",").map { words(String($0)) }.filter { !$0.isEmpty }
                case "name": r.name = text
                case "icon": r.icon = text
                case "color":
                    if let text, text.range(of: "^#[0-9A-Fa-f]{6}$", options: .regularExpression) != nil { r.color = text
                    } else { warnings.append(.init(line: entry.line, text: "color wants #RRGGBB")) }
                case "active", "passive": break
                default: warnings.append(.init(line: entry.line, text: "unknown key \"\(key)\""))
                }
            }
            (r.items, r.hidden) = items(section, &warnings)
            return r
        }
        return (rules, warnings)
    }

    /// The active line without unknown and double words; nil leaves it to [default]. An empty line means none.
    private static func items(_ section: IniFile.Section, _ warnings: inout [IniFile.Warning]) -> ([InfoItem]?, [InfoItem]) {
        func read(_ key: String) -> [InfoItem]? {
            guard let entry = section.entries[key] else { return nil }
            var out: [InfoItem] = []
            let names = entry.value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            for name in names where !name.isEmpty {
                guard let item = InfoItem(settingsName: name) else {
                    warnings.append(.init(line: entry.line, text: "unknown word \"\(name)\""))
                    continue
                }
                if !out.contains(item) { out.append(item) }
            }
            return out.isEmpty && !names.filter { !$0.isEmpty }.isEmpty ? nil : out
        }
        let active = read("active"), passive = read("passive") ?? []
        if let active, let both = active.first(where: passive.contains), let line = section.entries["passive"]?.line {
            warnings.append(.init(line: line, text: "\"\(both.settingsName)\" is active and passive, shown"))
        }
        return (active.map { Array($0.prefix(maxItems)) }, passive)
    }
}
