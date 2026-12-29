// ---metadata---
// @file Tests/TouchbarDataTests/ClaudeWindowTests.swift
// @description Claude context window by model (TCH-01 AC4): 1M from version 4.6 on, 200k before, as the models overview of platform.claude.com lists them on 2026-12-29.
// @layer test
// @depends TouchbarCore (ClaudeModel), TouchbarData (ClaudeReader)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-01)
// ---metadata---

import Testing
@testable import TouchbarCore
@testable import TouchbarData

struct ClaudeWindowTests {
    @Test("AC4: the window follows the model", arguments: [
        ("claude-opus-5-6", 1_000_000), ("claude-opus-5-5", 1_000_000), ("claude-fable-5-2", 1_000_000),
        ("claude-sonnet-5", 1_000_000), ("claude-haiku-5-5", 1_000_000), ("claude-opus-4-6", 1_000_000),
        ("claude-sonnet-4-5-20250929[1m]", 1_000_000),
        ("claude-haiku-4-5", 200_000), ("claude-sonnet-4-5-20250929", 200_000),
        ("claude-opus-4-20250514", 200_000), ("claude-3-5-sonnet-20241022", 200_000), ("claude-next", 200_000),
    ])
    func windowByModel(id: String, window: Int) {
        #expect(ClaudeModel.window(id) == window)
    }

    @Test("AC4: 186293 tokens on Opus 5.6 are 19 percent")
    func percent() {
        let turn = ClaudeReader.Turn(model: "claude-opus-5-6", effort: nil, contextUsed: 186_293, branch: nil)
        let d = HostDetails(contextUsed: turn.contextUsed, contextWindow: ClaudeReader.window(turn), readAt: 0)
        #expect(d.contextPercent == 19)
    }

    @Test("AC4: a use over 200k means the large window whatever the id says")
    func usedMoreThanSmall() {
        let turn = ClaudeReader.Turn(model: "claude-next", effort: nil, contextUsed: 200_001, branch: nil)
        #expect(ClaudeReader.window(turn) == 1_000_000)
    }
}
