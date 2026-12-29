// ---metadata---
// @file Sources/TouchbarCore/Details/AgyModel.swift
// @description agy (Antigravity) model ids, pure: split "gemini-4-carbon-medium" into the base id and the effort suffix, the Gemini family ("hydrogen", "carbon", "neon", ...) for the mascot colour, and the usage group of a model ("gemini" or "3p" for Claude and GPT) as in the agy usage buckets (ADR 0010).
// @layer business
// @depends none
// last-updated: 2026-12-10
// last-model: claude-opus-5-5
// last-change: create (agy host step 05)
// ---metadata---

import Foundation

public enum AgyModel {
    /// Effort suffixes agy appends to model ids.
    public static let efforts: Set<String> = ["none", "low", "medium", "high", "xhigh", "max"]

    /// "gemini-4-carbon-medium" -> ("gemini-4-carbon", "medium"); an id without a known suffix stays whole.
    public static func split(_ id: String) -> (base: String, effort: String?) {
        guard let dash = id.lastIndex(of: "-") else { return (id, nil) }
        let tail = String(id[id.index(after: dash)...])
        return efforts.contains(tail) ? (String(id[..<dash]), tail) : (id, nil)
    }

    /// "gemini-4-carbon-medium" -> "carbon"; nil for ids that are not "gemini-<version>-<family>...".
    public static func family(_ id: String?) -> String? {
        guard let id else { return nil }
        let parts = split(id.lowercased()).base.split(separator: "-").map(String.init)
        guard parts.count >= 3, parts[0] == "gemini" else { return nil }
        return parts[2]
    }

    /// Usage bucket group of a model: "3p" for Claude and GPT ids, else "gemini" (Gemini and the orchestrators).
    public static func usageGroup(_ id: String?) -> String {
        let lower = (id ?? "").lowercased()
        return lower.hasPrefix("claude") || lower.hasPrefix("gpt") ? "3p" : "gemini"
    }
}
