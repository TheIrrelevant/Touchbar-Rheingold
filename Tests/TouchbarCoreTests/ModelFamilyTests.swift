// ---metadata---
// @file Tests/TouchbarCoreTests/ModelFamilyTests.swift
// @description Model id to family (TCH-02 AC1, ids seen in the local host logs on 2026-12-29) and the read rule for slots without a model id (AC4).
// @layer test
// @depends TouchbarCore (ModelFamily, ReadRule)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-02)
// ---metadata---

import Testing
@testable import TouchbarCore

struct ModelFamilyTests {
    @Test("AC1: the id names the family", arguments: [
        ("gpt-6.3-astra", ModelFamily.openai), ("openai/gpt-6-luna", .openai), ("gpt", .openai), ("codex", .openai), ("o3", .openai),
        ("openrouter/nvidia/nemotron-3-ultra-550b-a55b:free", .nvidia), ("nemotron-3.5-super-vl:free", .nvidia),
        ("deepseek/deepseek-v4.1-flash-1214", .deepseek), ("moonshotai/kimi-k2.7-code", .kimi),
        ("gemini/gemini-4-neon-medium", .gemini), ("gemini-helium-high", .gemini), ("google/gemma-4-31b-it:free", .gemma),
        ("composer-2.5", .cursor), ("claude/haiku", .claude), ("claude-opus-5-6", .claude), ("grok-4.7", .grok),
        ("z-ai/glm-5", .glm), ("meta-llama/llama-4", .meta),
        ("<model>\nYou are powered by the model NVIDIA: Nemotron 3 Ultra (free)", .nvidia),
    ])
    func family(id: String, expected: ModelFamily) {
        #expect(ModelFamily.of(id) == expected)
    }

    @Test("AC1: an unknown id has no family", arguments: ["unknown-model-1", "auto", "default", "", "openrouter/free"])
    func unknown(id: String) {
        #expect(ModelFamily.of(id) == nil)
        #expect(ModelFamily.of(nil) == nil)
    }

    private func record(_ host: HostId, model: String?) -> SessionRecord {
        SessionRecord(host: host, session: "s", cwd: "/tmp", phase: .working, phaseSince: 0,
                      turnStartedAt: nil, updatedAt: 0, model: model)
    }

    @Test("AC4: only a slot without a model id asks the reader")
    func needsModel() {
        #expect(ReadRule.needsModel(record(.codex, model: nil)))
        #expect(!ReadRule.needsModel(record(.codex, model: "gpt-6.3-astra")))
        #expect(!ReadRule.needsModel(record(.claude, model: nil)))
    }

    @Test("AC4: an unchanged record is not read again")
    func noSecondRead() {
        #expect(ReadRule.shouldRead(force: false, updatedAt: 100, seen: nil, lastRead: nil, now: 1_000))
        #expect(!ReadRule.shouldRead(force: false, updatedAt: 100, seen: 100, lastRead: 1_000, now: 99_000))
        #expect(!ReadRule.shouldRead(force: false, updatedAt: 200, seen: 100, lastRead: 1_000, now: 5_999))
        #expect(ReadRule.shouldRead(force: false, updatedAt: 200, seen: 100, lastRead: 1_000, now: 6_000))
        #expect(ReadRule.shouldRead(force: true, updatedAt: 100, seen: 100, lastRead: 1_000, now: 1_001))
    }
}
