// ---metadata---
// @file Sources/TouchbarUI/Bar/InfoStrip.swift
// @description Draws the text of the bar: the title line with its capitals in the vertical middle, and the info items after it, each a thin line, a small caps label over a value, and a green / amber / red gauge where it has one.
// @layer frontend
// @depends AppKit, TouchbarCore (InfoChip); chip style and gauge ported from nokzon/touchbar-claude Sources/Details.swift (DetailsRenderer)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: create from DetailsChips, always visible and item by item (TCH-03)
// license: MIT License, Copyright (c) 2026 Janelle Tan (nokzon/touchbar-claude); full text in THIRD-PARTY-NOTICES.md
// ---metadata---

import AppKit
import TouchbarCore

enum InfoStrip {
    private static let titleFont = NSFont.systemFont(ofSize: 13, weight: .semibold)
    private static let labelFont = NSFont.systemFont(ofSize: 9, weight: .semibold)
    private static let valueFont = NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .medium)
    private static let gaugeWidth: CGFloat = 32

    /// One line, cut with an ellipsis at `width`.
    static func title(_ s: String, color: NSColor, x: CGFloat, width: CGFloat, in bounds: NSRect) {
        let baseline = bounds.midY - titleFont.capHeight / 2
        line(s, titleFont, color, x: x, baseline: baseline, width: width)
    }

    static func width(ofTitle s: String) -> CGFloat { size(s, titleFont) }

    /// Full width of a chip with the gap to the next one.
    static func width(of chip: InfoChip) -> Double {
        let value = size(chip.value, valueFont) + (chip.gauge == nil ? 0 : gaugeWidth + 5)
        return Double(max(size(chip.label, labelFont), value) + gapWidth)
    }

    private static let gapWidth: CGFloat = 20

    /// The chips from `x` on, each in its width; the line stands in the gap before it.
    static func draw(_ chips: [(chip: InfoChip, width: Double)], x start: CGFloat, in bounds: NSRect) {
        var x = start
        for (chip, full) in chips {
            NSColor(white: 1, alpha: 0.2).setFill()
            NSRect(x: x - gapWidth / 2, y: bounds.minY + 5, width: 1, height: bounds.height - 10).fill()
            let width = CGFloat(full) - gapWidth
            line(chip.label, labelFont, NSColor(white: 1, alpha: 0.45), x: x, baseline: bounds.maxY - 10, width: width)
            var valueX = x
            if let g = chip.gauge {
                gauge(g, x: x, y: bounds.minY + 6)
                valueX += gaugeWidth + 5
            }
            line(chip.value, valueFont, .white, x: valueX, baseline: bounds.minY + 5, width: x + width - valueX)
            x += CGFloat(full)
        }
    }

    private static func size(_ s: String, _ font: NSFont) -> CGFloat {
        ceil(NSAttributedString(string: s, attributes: [.font: font]).size().width) + 1
    }

    private static func gauge(_ part: Double, x: CGFloat, y: CGFloat) {
        let p = min(1, max(0, part))
        NSColor(white: 1, alpha: 0.18).setFill()
        NSRect(x: x, y: y, width: gaugeWidth, height: 6).fill()
        let color = p < 0.6 ? NSColor(srgbRed: 0.55, green: 0.82, blue: 0.49, alpha: 1)
            : p < 0.85 ? NSColor(srgbRed: 0.95, green: 0.76, blue: 0.31, alpha: 1)
            : NSColor(srgbRed: 0.91, green: 0.40, blue: 0.36, alpha: 1)
        color.setFill()
        NSRect(x: x, y: y, width: max(1, gaugeWidth * CGFloat(p)), height: 6).fill()
    }

    static func line(_ s: String, _ font: NSFont, _ color: NSColor, x: CGFloat, baseline: CGFloat, width: CGFloat) {
        guard width > 8 else { return }
        let text = NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color])
        text.draw(with: NSRect(x: x, y: baseline + font.descender, width: min(ceil(text.size().width) + 1, width),
                               height: font.ascender - font.descender),
                  options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
    }
}
