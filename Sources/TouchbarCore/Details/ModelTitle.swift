// ---metadata---
// @file Sources/TouchbarCore/Details/ModelTitle.swift
// @description Name of an LLM model as the bar writes it, pure: family, variant, version ("claude-opus-5-6" -> "Claude Opus 5.6", "gpt-6.3-astra" -> "GPT Astra 6.3"). Provider, ":tag", effort, date and size parts are left out.
// @layer business
// @depends AgyModel.swift (effort suffixes), ModelFamily.swift
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (2026-12-29: logo, model name and state are enough)
// ---metadata---

import Foundation

public enum ModelTitle {
    private static let spelling = ["gpt": "GPT", "glm": "GLM", "vl": "VL", "deepseek": "DeepSeek", "minimax": "MiniMax"]
    /// Parts that name no model: instruction tuning and the like.
    private static let noise: Set<String> = ["it", "instruct", "preview", "latest"]

    /// Nil for an empty id.
    public static func of(_ id: String) -> String? {
        var raw = id.split(separator: "[").first.map(String.init) ?? id
        raw = raw.split(separator: "/").last.map(String.init) ?? raw
        raw = raw.split(separator: ":").first.map(String.init) ?? raw
        var words: [String] = []
        var version: [String] = []
        for part in AgyModel.split(raw.lowercased()).base.split(separator: "-").map(String.init) {
            if let v = number(part) {
                version.append(v)
            } else if !isDate(part), !isSize(part), !noise.contains(part) {
                words.append(spelling[part] ?? part.prefix(1).uppercased() + part.dropFirst())
            }
        }
        if ModelFamily.of(id) == .claude, words.first != "Claude" { words.insert("Claude", at: 0) }
        if !version.isEmpty { words.append(version.prefix(2).joined(separator: ".")) }
        return words.isEmpty ? nil : words.joined(separator: " ")
    }

    /// "6.3" -> "6.3", "v4.1" -> "4.1", "k2.7" -> "K2.7", "5" -> "5"; nil for anything else, dates included.
    private static func number(_ s: String) -> String? {
        let digits = s.first == "v" || s.first == "k" ? String(s.dropFirst()) : s
        guard digits.count <= 4, digits.first?.isNumber == true, Double(digits) != nil,
              digits.contains(".") || digits.count <= 2 else { return nil }
        return s.first == "k" ? "K" + digits : digits
    }

    /// "20250929", "1214".
    private static func isDate(_ s: String) -> Bool { s.count >= 4 && s.allSatisfy(\.isNumber) }

    /// Parameter counts: "550b", "a55b", "31b".
    private static func isSize(_ s: String) -> Bool {
        guard s.last == "b" else { return false }
        let digits = s.dropLast().drop { $0 == "a" || $0 == "e" }
        return !digits.isEmpty && digits.allSatisfy(\.isNumber)
    }
}
