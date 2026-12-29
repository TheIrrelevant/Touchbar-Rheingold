// ---metadata---
// @file Sources/TouchbarUI/Menu/StatusMenu.swift
// @description Menu bar item: an "R", a status line, Show / Hide bar, Keep on Touch Bar and Pop up on change toggles, Connect hooks, Quit; a note when the private Touch Bar API is missing (menu-bar-only mode).
// @layer frontend
// @depends AppKit, TouchbarCore (Snapshot)
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: Connect hooks, status without hooks (TCH-05); earlier: Keep on Touch Bar and Pop up on change toggles (slice 1b.2)
// ---metadata---

import AppKit
import TouchbarCore

public final class StatusMenu: NSObject {
    public var onShow: (() -> Void)?
    public var onHide: (() -> Void)?
    public var onQuit: (() -> Void)?
    public var onSettings: (() -> Void)?
    public var onKeepChanged: ((Bool) -> Void)?
    public var onPopUpChanged: ((Bool) -> Void)?

    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let statusLine = NSMenuItem(title: "No agent sessions", action: nil, keyEquivalent: "")
    private let warningLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let connectItem = NSMenuItem(title: "Connect hooks", action: nil, keyEquivalent: "")
    private var copies: [() -> Void] = []
    private var empty = true
    /// False while no hook ever wrote a record.
    public var connected = true { didSet { if empty { statusLine.title = emptyTitle } } }
    private var keepItem: NSMenuItem!
    private var popUpItem: NSMenuItem!

    public init(touchBarAvailable: Bool) {
        super.init()
        item.button?.image = RTrayView.menuBarImage()
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.addItem(statusLine)
        if !touchBarAvailable {
            menu.addItem(NSMenuItem(title: "Touch Bar API not available: menu bar only", action: nil, keyEquivalent: ""))
        }
        menu.addItem(.separator())
        menu.addItem(action("Show on Touch Bar", #selector(show)))
        menu.addItem(action("Hide from Touch Bar", #selector(hide)))
        menu.addItem(.separator())
        keepItem = action("Keep on Touch Bar", #selector(toggleKeep))
        popUpItem = action("Pop up on change", #selector(togglePopUp))
        menu.addItem(keepItem)
        menu.addItem(popUpItem)
        menu.addItem(.separator())
        menu.addItem(action("Show settings.ini in Finder", #selector(settings)))
        menu.addItem(connectItem)
        warningLine.isHidden = true
        menu.addItem(warningLine)
        menu.addItem(.separator())
        menu.addItem(action("Quit Touchbar Rheingold", #selector(quit), key: "q"))
        item.menu = menu
    }

    /// Checkmarks for the two bar settings; Pop up on change only matters while Keep is off.
    public func setToggles(keep: Bool, popUp: Bool) {
        keepItem.state = keep ? .on : .off
        popUpItem.state = popUp ? .on : .off
        popUpItem.isEnabled = !keep
    }

    /// The first thing in settings.ini that is not understood, and how many more there are.
    public func setWarnings(_ all: [String]) {
        warningLine.isHidden = all.isEmpty
        warningLine.title = all.first.map { "settings.ini, \($0)" + (all.count > 1 ? " (+\(all.count - 1))" : "") } ?? ""
    }

    public func update(_ snapshot: Snapshot) {
        empty = snapshot.isEmpty
        statusLine.title = empty
            ? emptyTitle
            : snapshot.hosts.map { "\($0.host.displayName): \($0.state.label)" }.joined(separator: ", ")
    }

    private var emptyTitle: String { connected ? "No agent sessions" : "Hooks not connected" }

    /// One entry per program below "Connect hooks"; each copies the hook entries of its program.
    public func addConnect(_ entries: [(title: String, copy: () -> Void)]) {
        copies = entries.map(\.copy)
        let sub = NSMenu()
        for (i, e) in entries.enumerated() {
            let item = action(e.title, #selector(copyHooks(_:)))
            item.tag = i
            sub.addItem(item)
        }
        connectItem.submenu = sub
    }

    private func action(_ title: String, _ sel: Selector, key: String = "") -> NSMenuItem {
        let m = NSMenuItem(title: title, action: sel, keyEquivalent: key)
        m.target = self
        return m
    }

    @objc private func show() { onShow?() }
    @objc private func hide() { onHide?() }
    @objc private func settings() { onSettings?() }
    @objc private func copyHooks(_ item: NSMenuItem) { copies[item.tag]() }
    @objc private func quit() { onQuit?() }
    @objc private func toggleKeep() { onKeepChanged?(keepItem.state != .on) }
    @objc private func togglePopUp() { onPopUpChanged?(popUpItem.state != .on) }
}
