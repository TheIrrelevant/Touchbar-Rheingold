// ---metadata---
// @file Sources/TouchbarCore/Bar/BarLayout.swift
// @description Pure horizontal layout of the full-width bar: the content area on the left and the R button (hides the bar, gives the system buttons back) at the right end; says which of them a touch belongs to.
// @layer business
// @depends ARCHITECTURE.md section 10 (bar layout)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: title, info items and session keys (TCH-03); earlier: create (TCH-01)
// ---metadata---

import Foundation

public struct BarLayout: Equatable, Sendable {
    /// Full Touch Bar width that shows unclipped (the strip itself is 1004 pt).
    public static let fullWidth: Double = 1000
    public static let hideWidth: Double = 52
    public static let gap: Double = 8

    public var width: Double

    public init(width: Double = BarLayout.fullWidth) { self.width = width }

    /// Left edge of the R button.
    public var hideX: Double { max(0, width - Self.hideWidth) }
    /// The content runs from 0 to here.
    public var contentWidth: Double { max(0, hideX - Self.gap) }

    // TCH-03: [mark, title] | [info items] [keys of other sessions] [R]

    /// The logo or mascot at the far left.
    public static let markWidth: Double = 44
    /// Longest title; a longer one is cut.
    public static let titleMaximum: Double = 230
    /// Room of the line between title and items.
    public static let lineWidth: Double = 12

    /// Left edge of key `i` of `count`; keys are as wide as the R and stand left of it.
    public func keyX(_ i: Int, of count: Int) -> Double {
        hideX - Double(count - i) * (Self.hideWidth + Self.gap)
    }

    /// Where the info items start behind a title column of `title` points.
    public func infoX(title: Double) -> Double { Self.markWidth + min(title, Self.titleMaximum) + Self.lineWidth * 2 }

    /// Room for the info items between the title and `count` keys.
    public func infoWidth(title: Double, keys count: Int) -> Double { max(0, keyX(0, of: count) - Self.gap - infoX(title: title)) }

    public func keyIndex(x: Double, of count: Int) -> Int? {
        (0..<count).first { x >= keyX($0, of: count) && x <= keyX($0, of: count) + Self.hideWidth }
    }

    public func isHideButton(x: Double) -> Bool { x >= hideX && x <= width }
    public func isContent(x: Double) -> Bool { x >= 0 && x < contentWidth }
}
