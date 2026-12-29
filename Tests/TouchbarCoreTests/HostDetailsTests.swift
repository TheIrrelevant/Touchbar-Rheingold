// ---metadata---
// @file Tests/TouchbarCoreTests/HostDetailsTests.swift
// @description Level 2 pure labels: usage window labels, token and context labels with and without a window, time to reset, stale limits, model name prettifier.
// @layer business
// @depends TouchbarCore (HostDetails, UsageWindow, ModelName)
// last-updated: 2026-12-10
// last-model: claude-opus-5-5
// last-change: Gemini names and AgyModel (ADR 0010); earlier: provider prefix and :tag stripped (slice L2b)
// ---metadata---

import Testing
@testable import TouchbarCore

struct HostDetailsTests {
    @Test func windowLabels() {
        #expect(UsageWindow(minutes: 300, usedPercent: 0, resetsAt: nil).label == "5h")
        #expect(UsageWindow(minutes: 10080, usedPercent: 0, resetsAt: nil).label == "7d")
        #expect(UsageWindow(minutes: 45, usedPercent: 0, resetsAt: nil).label == "45m")
    }

    @Test func contextWithoutWindowShowsTokensOnly() {
        let d = HostDetails(contextUsed: 177_510, readAt: 0)
        #expect(d.contextPercent == nil)
        #expect(d.contextLabel == "178k ctx")
    }

    @Test func contextWithWindowShowsPercent() {
        let d = HostDetails(contextUsed: 150_000, contextWindow: 1_000_000, readAt: 0)
        #expect(d.contextPercent == 15)
        #expect(d.contextLabel == "150k / 1M (15%)")
        #expect(HostDetails.tokens(1_500_000) == "1.5M")
        #expect(HostDetails.tokens(950) == "950")
    }

    @Test func timeToReset() {
        let now: Int64 = 1_000_000
        #expect(HostDetails.until(now + 130 * 60_000, now: now) == "2h10m")
        #expect(HostDetails.until(now + 45 * 60_000, now: now) == "45m")
        #expect(HostDetails.until(now + 5 * 1440 * 60_000, now: now) == "5d")
        #expect(HostDetails.until(now - 1, now: now) == "now")
    }

    @Test func staleLimits() {
        let d = HostDetails(limitsAt: 0, readAt: 0)
        #expect(!d.limitsStale(now: 15 * 60_000))
        #expect(d.limitsStale(now: 15 * 60_000 + 1))
        #expect(!HostDetails(readAt: 0).limitsStale(now: .max))
    }

    @Test func modelNames() {
        #expect(ModelName.pretty("claude-opus-5-5") == "Opus 5.5")
        #expect(ModelName.pretty("claude-sonnet-4-5-20250929") == "Sonnet 4.5")
        #expect(ModelName.pretty("claude-opus-4-6[1m]") == "Opus 4.6")
        #expect(ModelName.pretty("gpt-5-codex") == "gpt-5-codex")
        #expect(ModelName.pretty("nvidia/nemotron-3-ultra-550b-a55b:free") == "nemotron-3-ultra-550b-a55b")
        #expect(ModelName.pretty("gemini-4-carbon") == "Gemini 4 Carbon")
    }

    @Test func agyModels() {
        #expect(AgyModel.split("gemini-4-carbon-medium") == ("gemini-4-carbon", "medium"))
        #expect(AgyModel.split("gemini-4-neon-xhigh") == ("gemini-4-neon", "xhigh"))
        #expect(AgyModel.split("claude-opus-5-5") == ("claude-opus-5-5", nil))
        #expect(AgyModel.family("gemini-4-hydrogen-high") == "hydrogen")
        #expect(AgyModel.family("Gemini-4-Neon") == "neon")
        #expect(AgyModel.family("claude-opus-5-5") == nil)
        #expect(AgyModel.family(nil) == nil)
        #expect(AgyModel.usageGroup("claude-sonnet-5-5") == "3p")
        #expect(AgyModel.usageGroup("gpt-6") == "3p")
        #expect(AgyModel.usageGroup("gemini-4-carbon-medium") == "gemini")
        #expect(AgyModel.usageGroup(nil) == "gemini")
    }
}
