// ---metadata---
// @file Sources/TouchbarData/Readers/AgyUsageSnapshot.swift
// @description Reads the agy plan usage snapshot <base>/v1/usage/agy.json written by the rheingold agy mode on Stop ({v, at, groups: [{id, name, windows: [{minutes, usedPercent, resetsAt}]}]}, times in epoch ms; ADR 0010 section 3) and returns the windows of one group ("gemini" or "3p").
// @layer data
// @depends Foundation, TouchbarCore (UsageWindow)
// last-updated: 2026-12-10
// last-model: claude-opus-5-5
// last-change: create (agy host step 05)
// ---metadata---

import Foundation
import TouchbarCore

enum AgyUsageSnapshot {
    static func defaultURL(base: URL) -> URL { base.appendingPathComponent("v1/usage/agy.json") }

    /// Limit windows of `group` and the snapshot time; nil when the file is missing, malformed or has no such group.
    static func read(_ url: URL, group: String) -> (limits: [UsageWindow], at: Int64?)? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return parse(data, group: group)
    }

    static func parse(_ data: Data, group: String) -> (limits: [UsageWindow], at: Int64?)? {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              (root["v"] as? NSNumber)?.intValue == 1,
              let groups = root["groups"] as? [[String: Any]],
              let g = groups.first(where: { $0["id"] as? String == group }),
              let windows = g["windows"] as? [[String: Any]] else { return nil }
        let limits = windows.compactMap { w -> UsageWindow? in
            guard let minutes = (w["minutes"] as? NSNumber)?.intValue,
                  let used = (w["usedPercent"] as? NSNumber)?.doubleValue else { return nil }
            return UsageWindow(minutes: minutes, usedPercent: used, resetsAt: (w["resetsAt"] as? NSNumber)?.int64Value)
        }
        guard !limits.isEmpty else { return nil }
        return (limits, (root["at"] as? NSNumber)?.int64Value)
    }
}
