// ---metadata---
// @file Tests/TouchbarCoreTests/ModelTitleTests.swift
// @description Model name on the bar (TCH-02 AC5): two examples and the ids of the local host logs.
// @layer test
// @depends TouchbarCore (ModelTitle)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-02 AC5)
// ---metadata---

import Testing
@testable import TouchbarCore

struct ModelTitleTests {
    @Test("AC5: the title is family, variant, version", arguments: [
        ("claude-opus-5-6", "Claude Opus 5.6"), ("gpt-6.3-astra", "GPT Astra 6.3"),
        ("claude-sonnet-4-5-20250929[1m]", "Claude Sonnet 4.5"), ("claude/haiku", "Claude Haiku"),
        ("openai/gpt-6-luna", "GPT Luna 6"), ("deepseek/deepseek-v4.1-flash-1214", "DeepSeek Flash 4.1"),
        ("openrouter/nvidia/nemotron-3-ultra-550b-a55b:free", "Nemotron Ultra 3"),
        ("moonshotai/kimi-k2.7-code", "Kimi Code K2.7"), ("gemini/gemini-4-neon-medium", "Gemini Neon 4"),
        ("gemini-helium-high", "Gemini Helium"), ("composer-2.5", "Composer 2.5"),
        ("google/gemma-4-31b-it:free", "Gemma 4"), ("grok-4.7", "Grok 4.7"), ("z-ai/glm-5", "GLM 5"),
    ])
    func title(id: String, expected: String) {
        #expect(ModelTitle.of(id) == expected)
    }

    @Test("AC5: an empty id has no title")
    func empty() {
        #expect(ModelTitle.of("") == nil)
    }
}
