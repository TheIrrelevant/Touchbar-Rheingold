// ---metadata---
// @file Sources/TouchbarCore/Settings/IniFile.swift
// @description Reads the text of an ini file, pure: sections in order with their keys and line numbers; ";" and "#" start a comment line, " ;" a comment behind a value. Lines that are neither come back as warnings.
// @layer business
// @depends none, adr/0011-settings-ini.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-04)
// ---metadata---

import Foundation

public struct IniFile: Equatable, Sendable {
    public struct Entry: Equatable, Sendable {
        public var value: String
        public var line: Int
    }

    public struct Warning: Equatable, Sendable {
        public var line: Int
        public var text: String
    }

    public struct Section: Equatable, Sendable {
        public var name: String
        public var line: Int
        public var entries: [String: Entry] = [:]
    }

    public private(set) var sections: [Section] = []
    /// What was not understood, with its line.
    public private(set) var warnings: [Warning] = []

    /// Section and key names are lower case; a section that comes twice is one section.
    public init(_ text: String) {
        var current: Int?
        for (i, raw) in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).enumerated() {
            let number = i + 1
            var line = raw.trimmingCharacters(in: .whitespaces)
            if let cut = line.range(of: " ;") { line = line[..<cut.lowerBound].trimmingCharacters(in: .whitespaces) }
            if line.isEmpty || line.hasPrefix(";") || line.hasPrefix("#") { continue }
            if line.hasPrefix("["), line.hasSuffix("]") {
                let name = line.dropFirst().dropLast().trimmingCharacters(in: .whitespaces).lowercased()
                if let known = sections.firstIndex(where: { $0.name == name }) {
                    current = known
                } else {
                    sections.append(Section(name: name, line: number))
                    current = sections.count - 1
                }
            } else if let eq = line.firstIndex(of: "="), let at = current {
                let key = line[..<eq].trimmingCharacters(in: .whitespaces).lowercased()
                let value = line[line.index(after: eq)...].trimmingCharacters(in: .whitespaces)
                sections[at].entries[key] = Entry(value: value, line: number)
            } else {
                warnings.append(Warning(line: number, text: "\"\(line)\" not understood"))
            }
        }
    }
}
