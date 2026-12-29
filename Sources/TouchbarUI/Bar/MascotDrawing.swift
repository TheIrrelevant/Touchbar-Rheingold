// ---metadata---
// @file Sources/TouchbarUI/Bar/MascotDrawing.swift
// @description Draws a model logo with the motion of its state (MascotMotion: idle, working loop, needs-you shake, done hop) and a small state dot.
// @layer frontend
// @depends AppKit, TouchbarCore (HostId, MascotState), StateColor.swift, MascotMotion.swift
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: the pixel marks of the hosts are gone (2026-12-29)
// ---metadata---

import AppKit
import TouchbarCore

enum MascotDrawing {
    /// `elapsed` = seconds since this host entered its current state (one-shot motions restart per state).
    static func draw(_ logo: NSImage, host: HostId, state: MascotState, elapsed: Double, in rect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext else { return }
        let size = logo.size
        let origin = NSPoint(x: (rect.midX - size.width / 2).rounded(), y: (rect.midY - size.height / 2).rounded())
        let pose = MascotMotion.pose(host: host, state: state, elapsed: elapsed)
        c.saveGState()
        // Offset, then scale around the bottom centre so squash keeps the logo on its floor.
        c.translateBy(x: origin.x + size.width / 2 + pose.dx, y: origin.y + pose.dy)
        c.scaleBy(x: pose.sx, y: pose.sy)
        logo.draw(in: NSRect(x: -size.width / 2, y: 0, width: size.width, height: size.height))
        c.restoreGState()
        guard state != .ready, pose.dotVisible else { return }
        // State dot at the lower right of the logo box.
        StateColor.of(state).setFill()
        NSBezierPath(ovalIn: NSRect(x: rect.maxX - 6, y: rect.minY, width: 6, height: 6)).fill()
    }
}
