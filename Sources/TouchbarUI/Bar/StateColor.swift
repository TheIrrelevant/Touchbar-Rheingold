// ---metadata---
// @file Sources/TouchbarUI/Bar/StateColor.swift
// @description Colours of the bar: one per session state (text and state dot) and the Gemini logo by model family (2026-12-10: hydrogen blue, carbon grey, neon a neon green; others violet).
// @layer frontend
// @depends AppKit, TouchbarCore (MascotState, AgyModel)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create, from GenericMascot and AgyMascot, whose pixel marks are gone (2026-12-29)
// ---metadata---

import AppKit
import TouchbarCore

enum StateColor {
    static func of(_ state: MascotState) -> NSColor {
        switch state {
        case .ready: return NSColor(white: 0.62, alpha: 1)
        case .working: return NSColor(red: 0.36, green: 0.62, blue: 1.0, alpha: 1)
        case .needsYou: return NSColor(red: 1.0, green: 0.58, blue: 0.16, alpha: 1)
        case .done: return NSColor(red: 0.30, green: 0.82, blue: 0.45, alpha: 1)
        }
    }
}

enum GeminiColor {
    static func hex(for model: String?) -> String {
        // "gemini/gemini-4-neon-high" -> "gemini-4-neon-high".
        switch AgyModel.family(model?.split(separator: "/").last.map(String.init)) {
        case "hydrogen": return "#4C8DFF"
        case "carbon": return "#9AA0A6"
        case "neon": return "#39FF14"
        default: return "#B388FF"
        }
    }
}
