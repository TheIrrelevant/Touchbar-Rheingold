// ---metadata---
// @file Tests/TouchbarCoreTests/ModelSettingsTests.swift
// @description settings.ini (TCH-04): active and passive items per model (AC1), a model of one's own (AC2), broken lines (AC3), and that the shipped file covers every model family.
// @layer test
// @depends TouchbarCore (ModelSettings, IniFile), Resources/settings.default.ini, Resources/icons
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-04)
// ---metadata---

import Foundation
import Testing
@testable import TouchbarCore

struct ModelSettingsTests {
    private static let resources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources")
    private let shipped = (try? String(contentsOf: resources.appendingPathComponent("settings.default.ini"), encoding: .utf8)) ?? ""

    @Test("AC1: active and passive per model")
    func perModel() {
        let s = ModelSettings(user: "[claude]\nactive = context, weekly\npassive = effort, 5h, session\n", defaults: shipped)
        #expect(s.look(for: "claude-opus-5-6").items == [.context, .weekly])
        #expect(s.look(for: "claude-opus-5-6").icon == "mascot")
        #expect(s.look(for: "gpt-6.3-astra").items == [.effort, .context, .fiveHour, .weekly, .session])
        #expect(s.warnings.isEmpty)
    }

    @Test("AC1: the default counts for every model, seven items at most")
    func defaults() {
        let s = ModelSettings(user: "[default]\nactive = age, branch, session, weekly, 5h, context, effort, age\n", defaults: shipped)
        #expect(s.look(for: "gpt-6").items == [.age, .branch, .session, .weekly, .fiveHour, .context, .effort])
        #expect(s.look(for: "unknown-model-1").items.count == 7)
        #expect(s.look(for: "unknown-model-1").icon == nil)
        #expect(ModelSettings(user: "[kimi]\npassive = effort\n", defaults: shipped).look(for: "kimi-k2.7").items == [.context, .fiveHour, .weekly, .session])
        #expect(ModelSettings(user: "[kimi]\nactive =\n", defaults: shipped).look(for: "kimi-k2.7").items.isEmpty)
    }

    @Test("AC1: a word in both lines is shown, with a warning")
    func both() {
        let s = ModelSettings(user: "[default]\nactive = context\npassive = context\n", defaults: shipped)
        #expect(s.look(for: "gpt-6").items == [.context])
        #expect(s.warnings == ["line 3: \"context\" is active and passive, shown"])
    }

    @Test("AC2: a model of one's own")
    func own() {
        let s = ModelSettings(user: """
        [my-model]
        match = my-model, house llm   ; two ways
        name = My Model
        icon = my-model.svg
        color = #FF8800
        [flash]
        match = gemini neon
        icon = neon.png
        """, defaults: shipped)
        let mine = s.look(for: "acme/my-model-2")
        #expect(mine.name == "My Model" && mine.icon == "my-model.svg" && mine.color == "#FF8800")
        #expect(mine.items == InfoItem.standard)
        #expect(s.look(for: "house-llm").icon == "my-model.svg")
        #expect(s.look(for: "gemini-4-neon-high").icon == "neon.png")
        #expect(s.look(for: "gemini-4-carbon").icon == "gemini.svg")
        #expect(s.warnings.isEmpty)
    }

    @Test("AC3: broken lines are skipped and named")
    func broken() {
        let s = ModelSettings(user: "nonsense\n[default]\nactive = effort, foo\nsize = 3\ncolor = red\n[mine]\nicon = a.svg\n", defaults: shipped)
        #expect(s.look(for: "gpt-6").items == [.effort])
        #expect(s.warnings == ["line 1: \"nonsense\" not understood", "line 3: unknown word \"foo\"", "line 4: unknown key \"size\"",
                               "line 5: color wants #RRGGBB", "[mine] needs a match line"])
        #expect(ModelSettings(user: "[default]\nactive = foo\n", defaults: shipped).look(for: "gpt-6").items == InfoItem.standard)
        for text in ["", "[", "=\n[]\n= =", "\r\n;"] {
            let look = ModelSettings(user: text, defaults: shipped).look(for: "claude-opus-5-6")
            #expect(look.items == InfoItem.standard && look.icon == "mascot")
        }
        #expect(ModelSettings().look(for: "gpt-6").items == InfoItem.standard)
    }

    @Test("AC2: the shipped file has an icon for every family", arguments: ModelFamily.allCases)
    func shippedIcons(family: ModelFamily) throws {
        let icon = try #require(ModelSettings(defaults: shipped).look(for: nil, family: family).icon)
        #expect(icon == "mascot" || FileManager.default.fileExists(atPath: Self.resources.appendingPathComponent("icons/\(icon)").path))
        #expect(ModelSettings(user: shipped).warnings.isEmpty)
    }
}
