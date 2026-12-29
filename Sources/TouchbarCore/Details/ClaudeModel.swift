// ---metadata---
// @file Sources/TouchbarCore/Details/ClaudeModel.swift
// @description Context window of a Claude model id, pure: version 4.6 and later has 1M tokens, earlier ones 200k (platform.claude.com models overview, 2026-12-29); an id marked "[1m]" is 1M.
// @layer business
// @depends none
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-01 AC4)
// ---metadata---

import Foundation

public enum ClaudeModel {
    public static let largeWindow = 1_000_000
    public static let smallWindow = 200_000

    public static func window(_ id: String) -> Int {
        if id.contains("[1m]") { return largeWindow }
        guard let v = version(id) else { return smallWindow }
        return v.major > 4 || (v.major == 4 && v.minor >= 6) ? largeWindow : smallWindow
    }

    /// "claude-opus-5-6" -> 5.6, "claude-opus-4-20250514" -> 4.0, "claude-3-5-sonnet-20241022" -> 3.5;
    /// a date is no version part. Nil without a number.
    static func version(_ id: String) -> (major: Int, minor: Int)? {
        let numbers = id.split(separator: "-").drop { Int($0) == nil }
            .prefix { $0.count <= 2 && Int($0) != nil }.compactMap { Int($0) }
        guard let major = numbers.first else { return nil }
        return (major, numbers.count > 1 ? numbers[1] : 0)
    }
}
