// ---metadata---
// @file Sources/TouchbarCore/Status/SessionRow.swift
// @description Which session fills the bar and which stand as keys beside the R, pure. Without a tap a session that needs you takes the bar; a tap pins a session until it ends. Keys keep the order in which the app first saw the sessions.
// @layer business
// @depends Snapshot.swift (HostSummary), Aggregator.swift (sessions)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create (TCH-03)
// ---metadata---

import Foundation

public extension HostSummary {
    /// Identity of the focus session across refreshes.
    var key: String { "\(host.rawValue).\(focus.session)" }
}

public struct SessionRow: Equatable, Sendable {
    public static let maxKeys = 5

    /// The session in the bar; nil without any session.
    public private(set) var shown: HostSummary?
    /// The other sessions with a key of their own.
    public private(set) var keys: [HostSummary] = []
    /// The sessions behind the "+n" key.
    public private(set) var rest: [HostSummary] = []
    public private(set) var pinned = false
    private var order: [String] = []

    public init() {}

    /// Keys on the bar, the "+n" key included.
    public var keyCount: Int { keys.count + (rest.isEmpty ? 0 : 1) }

    public mutating func update(_ sessions: [HostSummary]) {
        order = order.filter { k in sessions.contains { $0.key == k } }
        for s in sessions where !order.contains(s.key) { order.append(s.key) }

        let current = sessions.first { $0.key == shown?.key }
        if current == nil { pinned = false }
        let first = sessions.max { ($0.state, $0.focus.updatedAt) < ($1.state, $1.focus.updatedAt) }
        if let current, pinned || current.state == .needsYou || first?.state != .needsYou {
            shown = current
        } else {
            shown = first
        }
        arrange(sessions.filter { $0.key != shown?.key })
    }

    /// A tap on a key: this session stays in the bar until another tap or its end.
    public mutating func select(_ key: String) {
        guard let next = (keys + rest).first(where: { $0.key == key }), let old = shown else { return }
        let all = keys + rest + [old]
        shown = next
        pinned = true
        arrange(all.filter { $0.key != key })
    }

    private mutating func arrange(_ others: [HostSummary]) {
        let ranked = others.sorted {
            let a = $0.state == .needsYou, b = $1.state == .needsYou
            return a != b ? a : $0.focus.updatedAt > $1.focus.updatedAt
        }
        let room = others.count > Self.maxKeys ? Self.maxKeys - 1 : Self.maxKeys
        let visible = Set(ranked.prefix(room).map(\.key))
        keys = order.filter { visible.contains($0) }.compactMap { k in others.first { $0.key == k } }
        rest = ranked.filter { !visible.contains($0.key) }
    }
}
