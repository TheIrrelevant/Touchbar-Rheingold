// ---metadata---
// @file Tests/TouchbarDataTests/SettingsStoreTests.swift
// @description The settings files of the user (TCH-04 AC4), in a temporary folder: created once, never overwritten, read again after a change, also when the editor replaces the file.
// @layer test
// @depends TouchbarData (SettingsStore), TouchbarCore (ModelSettings)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-04)
// ---metadata---

import Foundation
import Testing
@testable import TouchbarCore
@testable import TouchbarData

struct SettingsStoreTests {
    private let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

    private func store() throws -> SettingsStore {
        let shipped = root.appendingPathComponent("shipped")
        try FileManager.default.createDirectory(at: shipped.appendingPathComponent("icons"), withIntermediateDirectories: true)
        try "[default]\nactive = effort, context, 5h, weekly, session\n[openai]\nicon = openai.svg\n"
            .write(to: shipped.appendingPathComponent("settings.default.ini"), atomically: true, encoding: .utf8)
        try "<svg/>".write(to: shipped.appendingPathComponent("icons/openai.svg"), atomically: true, encoding: .utf8)
        return SettingsStore(base: root.appendingPathComponent("home"), shipped: shipped)
    }

    @Test("AC4: created once and read again after a change")
    func createdAndRead() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let s = try store()
        s.createMissing()
        #expect(FileManager.default.fileExists(atPath: s.icons.appendingPathComponent("openai.svg").path))
        #expect(s.changed()?.look(for: "gpt-6").items == InfoItem.standard)
        #expect(s.changed() == nil)

        // atomically = the file is replaced, as many editors do.
        try "[default]\nactive = effort\n".write(to: s.file, atomically: true, encoding: .utf8)
        let next = try #require(s.changed())
        #expect(next.look(for: "gpt-6").items == [.effort])
        #expect(next.look(for: "gpt-6").icon == "openai.svg")

        try "<svg></svg>".write(to: s.icons.appendingPathComponent("mine.svg"), atomically: true, encoding: .utf8)
        #expect(s.changed() != nil)
    }

    @Test("AC4: a file of the user is never overwritten")
    func kept() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let s = try store()
        s.createMissing()
        try "[default]\nactive = age\n".write(to: s.file, atomically: true, encoding: .utf8)
        try store().createMissing()
        #expect(try String(contentsOf: s.file, encoding: .utf8) == "[default]\nactive = age\n")
    }

    @Test("AC4: without any file the shipped settings count")
    func missing() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        #expect(try store().changed()?.look(for: "gpt-6").icon == "openai.svg")
    }
}
