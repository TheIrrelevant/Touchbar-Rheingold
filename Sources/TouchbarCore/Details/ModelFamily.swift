// ---metadata---
// @file Sources/TouchbarCore/Details/ModelFamily.swift
// @description Family of an LLM model id, pure: "openrouter/nvidia/nemotron-3-ultra-550b-a55b:free" -> nvidia, "gpt-6.3-astra" -> openai. The first word of the id that a family knows decides; provider names such as openrouter or google say nothing. Raw values are the section names of settings.ini.
// @layer business
// @depends none
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: no host marks any more (2026-12-29); earlier: create (TCH-02)
// ---metadata---

import Foundation

public enum ModelFamily: String, CaseIterable, Sendable {
    case claude, openai, gemini, gemma, deepseek, nvidia, kimi, cursor, grok, qwen, glm, mistral, meta, minimax

    /// Word starts per family; `cursor` covers its own Composer models.
    private static let words: [(prefix: String, family: ModelFamily)] = [
        ("claude", .claude), ("anthropic", .claude), ("opus", .claude), ("sonnet", .claude), ("haiku", .claude), ("fable", .claude),
        ("gpt", .openai), ("openai", .openai), ("codex", .openai), ("chatgpt", .openai),
        ("gemini", .gemini), ("gemma", .gemma), ("deepseek", .deepseek),
        ("nvidia", .nvidia), ("nemotron", .nvidia), ("kimi", .kimi), ("moonshot", .kimi),
        ("composer", .cursor), ("cursor", .cursor), ("grok", .grok), ("qwen", .qwen), ("qwq", .qwen),
        ("glm", .glm), ("mistral", .mistral), ("devstral", .mistral), ("codestral", .mistral),
        ("llama", .meta), ("minimax", .minimax),
    ]

    /// Nil for an unknown or empty id: the bar then shows no logo.
    public static func of(_ id: String?) -> ModelFamily? {
        guard let id else { return nil }
        for word in id.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }) {
            if let hit = words.first(where: { word.hasPrefix($0.prefix) }) { return hit.family }
            // OpenAI's o-series: "o3", "o4".
            if word.count == 2, word.first == "o", word.last?.isNumber == true { return .openai }
        }
        return nil
    }
}
