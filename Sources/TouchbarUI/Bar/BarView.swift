// ---metadata---
// @file Sources/TouchbarUI/Bar/BarView.swift
// @description The full-width bar: at the left the Claude mascot or model logo, the model name and the state of the shown session, then its info items; at the right a key per other session and the R that hides the bar. Tap a key to show its session, tap the rest to jump to the window of the shown one.
// @layer frontend
// @depends AppKit, TouchbarCore (SessionRow, BarLayout, InfoChip, ModelSettings, ModelFamily, ModelTitle), RTrayView.swift, StateColor.swift, MascotDrawing.swift, ModelIcons.swift, InfoStrip.swift, ARCHITECTURE.md section 10 (bar layout)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: empty bar without hooks (TCH-05); earlier: icon, name and items from settings.ini (TCH-04); earlier: one session with its details, the others as keys (TCH-03)
// ---metadata---

import AppKit
import TouchbarCore

public final class BarView: NSView {
    public static let width = CGFloat(BarLayout.fullWidth)

    public var row = SessionRow() { didSet { needsDisplay = true } }
    /// Seconds since launch, for animation; epoch ms for ages and resets.
    public var clock: (t: Double, nowMs: Int64) = (0, 0)
    /// False while no hook ever wrote a record: an empty bar then says so instead of "No agent sessions".
    public var connected = true { didSet { needsDisplay = true } }
    public var onSelect: ((String) -> Void)?
    public var onOpen: ((HostSummary) -> Void)?
    /// The R at the right end: hide the bar, the system buttons come back.
    public var onHide: (() -> Void)?
    /// Cached Level 2 details of a session (nil = none).
    public var detailsFor: (HostSummary) -> HostDetails? = { _ in nil }
    /// Icon, name and info items per model (settings.ini); an unknown model shows text only.
    public var settings = ModelSettings()
    public var icons = ModelIcons()
    /// When each session entered its current state (seconds on `clock.t`), so animations restart per state.
    private var stateSince: [String: (MascotState, Double)] = [:]
    private let layout = BarLayout()

    public init() {
        super.init(frame: NSRect(x: 0, y: 0, width: Self.width, height: 30))
        let tap = NSClickGestureRecognizer(target: self, action: #selector(tapped(_:)))
        tap.allowedTouchTypes = .direct
        addGestureRecognizer(tap)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    public override var intrinsicContentSize: NSSize { NSSize(width: Self.width, height: 30) }

    @objc private func tapped(_ g: NSClickGestureRecognizer) {
        let x = Double(g.location(in: self).x)
        if layout.isHideButton(x: x) {
            onHide?()
        } else if let i = layout.keyIndex(x: x, of: row.keyCount) {
            // The "+n" key shows the next session behind it.
            if let s = i < row.keys.count ? row.keys[i] : row.rest.first { onSelect?(s.key) }
        } else if x < layout.keyX(0, of: row.keyCount), let s = row.shown {
            onOpen?(s)
        }
    }

    public override func draw(_ dirtyRect: NSRect) {
        RTrayView.drawR(in: keyRect(CGFloat(layout.hideX), waiting: false))
        guard let s = row.shown else {
            drawEmpty()
            return
        }
        drawShown(s)
        for (i, other) in row.keys.enumerated() {
            let waiting = other.state == .needsYou && blink(other)
            let r = keyRect(CGFloat(layout.keyX(i, of: row.keyCount)), waiting: waiting)
            let box = NSRect(x: r.midX - 20, y: r.minY, width: 40, height: r.height)
            if !drawMark(other, in: box) { InfoStrip.title(name(other), color: .white, x: r.minX + 4, width: r.width - 8, in: bounds) }
        }
        if !row.rest.isEmpty {
            let r = keyRect(CGFloat(layout.keyX(row.keys.count, of: row.keyCount)), waiting: false)
            InfoStrip.title("+\(row.rest.count)", color: .white, x: r.midX - 9, width: 30, in: bounds)
        }
    }

    private func drawEmpty() {
        guard !connected else { return InfoStrip.title("No agent sessions", color: .secondaryLabelColor, x: 10, width: 300, in: bounds) }
        let title = "Hooks not connected", w = InfoStrip.width(ofTitle: title)
        InfoStrip.title(title, color: StateColor.of(.needsYou), x: 10, width: w, in: bounds)
        InfoStrip.title("Menu bar: R > Connect hooks", color: .secondaryLabelColor, x: 10 + w + 16, width: 400, in: bounds)
    }

    /// Mark, "Claude Opus 5.6 - working", then the info items that fit left of the keys.
    private func drawShown(_ s: HostSummary) {
        let marked = drawMark(s, in: NSRect(x: 0, y: 0, width: 40, height: bounds.height))
        let x = marked ? CGFloat(BarLayout.markWidth) : 6
        let color = StateColor.of(s.state).withAlphaComponent(s.state == .needsYou && !blink(s) ? 0.35 : 1)
        // As wide as the longest state of this model, so the items stand still when the state changes.
        let column = InfoStrip.width(ofTitle: "\(name(s)) - \(MascotState.needsYou.label)")
        InfoStrip.title("\(name(s)) - \(s.state.label)", color: color, x: x, width: min(column, CGFloat(BarLayout.titleMaximum)), in: bounds)
        let chips = InfoChip.make(look(s).items, session: s, details: detailsFor(s), now: clock.nowMs)
        let room = layout.infoWidth(title: Double(column), keys: row.keyCount)
        InfoStrip.draw(InfoChip.arrange(chips, width: room, measure: InfoStrip.width(of:)), x: CGFloat(layout.infoX(title: Double(column))), in: bounds)
    }

    /// Name from settings.ini, else from the model id, else the name of the host.
    private func name(_ s: HostSummary) -> String { look(s).name ?? model(s).flatMap(ModelTitle.of) ?? s.host.displayName }

    /// A Claude Code session is a Claude one before its model is known.
    private func look(_ s: HostSummary) -> ModelLook { settings.look(for: model(s), family: s.host == .claude ? .claude : nil) }

    private func model(_ s: HostSummary) -> String? { s.focus.model ?? detailsFor(s)?.model }

    /// The dark rounded key of the R and the sessions; orange while its session waits. Returns its frame.
    private func keyRect(_ x: CGFloat, waiting: Bool) -> NSRect {
        let r = NSRect(x: x, y: 0, width: CGFloat(BarLayout.hideWidth), height: bounds.height)
        (waiting ? StateColor.of(.needsYou).withAlphaComponent(0.55) : NSColor(white: 0.21, alpha: 1)).setFill()
        NSBezierPath(roundedRect: r, xRadius: 6, yRadius: 6).fill()
        return r
    }

    private func elapsed(_ s: HostSummary) -> Double {
        if stateSince[s.key]?.0 != s.state { stateSince[s.key] = (s.state, clock.t) }
        return clock.t - (stateSince[s.key]?.1 ?? clock.t)
    }

    /// On and off about once a second, starting with on.
    private func blink(_ s: HostSummary) -> Bool { Int(elapsed(s) * 2) % 2 == 0 }

    /// The Claude mascot (icon = mascot; port of touchbar-claude, MIT) or the icon of the model, 40 pt wide;
    /// false without an icon (nothing drawn). Gemini without a colour of its own has one per model line.
    @discardableResult
    private func drawMark(_ s: HostSummary, in r: NSRect) -> Bool {
        let look = look(s), model = model(s)
        guard let icon = look.icon else { return false }
        if icon == ModelSettings.mascot {
            ClaudeMascot.draw(state: s.state, elapsed: elapsed(s), in: r)
        } else if let logo = icons.image(icon, hex: look.color ?? (ModelFamily.of(model) == .gemini ? GeminiColor.hex(for: model) : "#FFFFFF")) {
            MascotDrawing.draw(logo, host: s.host, state: s.state, elapsed: elapsed(s), in: r.insetBy(dx: 0, dy: 3))
        } else {
            return false
        }
        return true
    }
}
