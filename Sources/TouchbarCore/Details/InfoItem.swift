// ---metadata---
// @file Sources/TouchbarCore/Details/InfoItem.swift
// @description The seven facts the bar can show after the title (effort, context, 5h and weekly plan usage, session folder, branch, age), pure: label, value and gauge of a session, and how they share the room: all in full while it lasts, then shorter, then fewer.
// @layer business
// @depends HostDetails.swift, Status/Snapshot.swift (HostSummary), adr/0008-level-2-host-readers.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: words for settings.ini (TCH-04); earlier: create (TCH-03)
// ---metadata---

import Foundation

public enum InfoItem: String, CaseIterable, Sendable {
    case effort, context, fiveHour, weekly, session, branch, age

    public static let standard: [InfoItem] = [.effort, .context, .fiveHour, .weekly, .session]

    /// The word in settings.ini.
    public var settingsName: String { self == .fiveHour ? "5h" : rawValue }

    public init?(settingsName: String) {
        guard let item = Self.allCases.first(where: { $0.settingsName == settingsName }) else { return nil }
        self = item
    }

    /// Names may be cut with an ellipsis when the bar gets tight; numbers may not.
    public var isName: Bool { self == .session || self == .branch }

    var label: String {
        switch self {
        case .effort: return "EFFORT"
        case .context: return "CONTEXT"
        case .fiveHour: return "5H"
        case .weekly: return "WEEK"
        case .session: return "SESSION"
        case .branch: return "BRANCH"
        case .age: return "AGE"
        }
    }
}

public struct InfoChip: Equatable, Sendable {
    public var item: InfoItem
    public var label: String
    public var value: String
    /// 0...1 for a gauge in front of the value.
    public var gauge: Double?
    /// The value without its extra (the reset time), for a tight bar.
    public var short: String?

    /// The items of a session that have a value, in the given order.
    public static func make(_ items: [InfoItem], session s: HostSummary, details d: HostDetails?, now: Int64) -> [InfoChip] {
        items.compactMap { item in
            guard let (value, gauge) = fact(item, s, d, now), !value.isEmpty else { return nil }
            return InfoChip(item: item, label: item.label, value: value, gauge: gauge,
                            short: item == .fiveHour ? value.split(separator: " ").first.map(String.init) : nil)
        }
    }

    /// Least room of a cut name, its gap included.
    public static let nameMinimum: Double = 70

    /// The chips with their widths inside `width`. `measure` = full width of a chip, gap included. When they do
    /// not fit: first the names are cut, then the short values are used, then plan usage loses its gauges, then the last
    /// chip drops.
    public static func arrange(_ chips: [InfoChip], width: Double, measure: (InfoChip) -> Double) -> [(chip: InfoChip, width: Double)] {
        guard !chips.isEmpty else { return [] }
        let shorter = chips.map { c -> InfoChip in
            var c = c
            if let s = c.short { c.value = s }
            return c
        }
        let plain = shorter.map { c -> InfoChip in
            var c = c
            if c.item == .fiveHour || c.item == .weekly { c.gauge = nil }
            return c
        }
        for row in [chips, shorter, plain] {
            let full = row.map(measure)
            let missing = full.reduce(0, +) - width
            if missing <= 0 { return Array(zip(row, full)).map { ($0.0, $0.1) } }
            let spare = zip(row, full).map { $0.item.isName ? max(0, $1 - nameMinimum) : 0 }
            let total = spare.reduce(0, +)
            if total >= missing { return row.indices.map { (row[$0], full[$0] - missing * spare[$0] / total) } }
        }
        return arrange(Array(chips.dropLast()), width: width, measure: measure)
    }

    private static func fact(_ item: InfoItem, _ s: HostSummary, _ d: HostDetails?, _ now: Int64) -> (String, Double?)? {
        switch item {
        case .effort:
            return d?.effort.map { ($0.prefix(1).uppercased() + $0.dropFirst(), nil) }
        case .context:
            guard let used = d?.contextUsed else { return nil }
            guard let window = d?.contextWindow, window > 0 else { return (HostDetails.tokens(used), nil) }
            return ("\(HostDetails.tokens(used))/\(HostDetails.tokens(window))", Double(used) / Double(window))
        case .fiveHour:
            guard let w = d?.limits.first(where: { $0.minutes < 1440 }) else { return nil }
            let reset = w.resetsAt.map { " ↻" + HostDetails.until($0, now: now) } ?? ""
            return ("\(Int(w.usedPercent.rounded()))%\(reset)", w.usedPercent / 100)
        case .weekly:
            guard let w = d?.limits.first(where: { $0.minutes >= 1440 }) else { return nil }
            return ("\(Int(w.usedPercent.rounded()))%", w.usedPercent / 100)
        case .session:
            return (s.focus.folderName, nil)
        case .branch:
            return d?.branch.map { ($0, nil) }
        case .age:
            guard let start = d?.startedAt else { return nil }
            let m = max(0, now - start) / 60_000
            return (m >= 60 ? "\(m / 60)h\(m % 60)m" : "\(m)m", nil)
        }
    }
}
