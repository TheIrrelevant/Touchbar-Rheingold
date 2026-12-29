// ---metadata---
// @file Sources/TouchbarRheingold/AppDelegate.swift
// @description Composition root: wires the session source, the R tray item, the system modal bar, the menu and the redraw timers; every bar show / hide goes through BarCoordinator; pid file, quit request and idle quit (ADR 0007); SessionRow picks the shown session, its Level 2 details come through DetailsLoader (ADR 0008).
// @layer entry
// @depends TouchbarCore, TouchbarData, TouchbarPlatform, TouchbarUI, BarCoordinator.swift, DetailsLoader.swift, BundleArt.swift, ARCHITECTURE.md sections 5 and 10
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: summary for the smoke test (TCH-07); earlier: hooks not connected (TCH-05); earlier: one session fills the bar, keys select another (TCH-03)
// ---metadata---

import AppKit
import QuartzCore
import TouchbarCore
import TouchbarData
import TouchbarPlatform
import TouchbarUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSTouchBarDelegate {
    private let trayId = NSTouchBarItem.Identifier("com.kraftreich.TouchbarRheingold.tray")
    private let mainId = NSTouchBarItem.Identifier("com.kraftreich.TouchbarRheingold.main")
    let demoPace = Demo.pace(CommandLine.arguments)
    private lazy var source: SessionSource = demoPace == nil ? SessionDirectory() : Demo()
    private let barView = BarView()
    private let trayView = RTrayView()
    private let started = CACurrentMediaTime()
    private var bar: NSTouchBar!
    private var tray: NSCustomTouchBarItem?
    private var menu: StatusMenu!
    private var coordinator: BarCoordinator!
    private var snapshot = Snapshot.empty
    private var tick: Timer?
    private var animation: Timer?
    private var quitObserver: NSObjectProtocol?
    private var idle = IdleClock()
    private let details = DetailsLoader()
    private let settings = SettingsLink(), hooks = HooksLink()
    private var row = SessionRow()

    func applicationDidFinishLaunching(_ notification: Notification) {
        Lifecycle.writePid()
        BundleArt.load(into: barView)
        quitObserver = Lifecycle.observeQuit { NSApp.terminate(nil) }

        bar = NSTouchBar()
        bar.delegate = self
        bar.defaultItemIdentifiers = [mainId]

        let available = PrivateTouchBar.isAvailable
        coordinator = BarCoordinator(
            present: { [weak self] in
                guard let self, available else { return }
                PrivateTouchBar.present(self.bar, trayId: self.trayId)
            },
            minimize: { [weak self] in
                guard let self, available else { return }
                PrivateTouchBar.minimize(self.bar)
                self.showTray()
            }
        )

        menu = StatusMenu(touchBarAvailable: available)
        menu.onShow = { [weak self] in self?.coordinator.send(.userShow) }
        menu.onHide = { [weak self] in self?.coordinator.send(.userHide) }
        menu.onQuit = { NSApp.terminate(nil) }
        menu.onKeepChanged = { [weak self] on in self?.coordinator.setKeep(on); self?.syncToggles() }
        menu.onPopUpChanged = { [weak self] on in self?.coordinator.setPopUp(on); self?.syncToggles() }
        syncToggles()
        settings.start(bar: barView, menu: menu)
        hooks.start(bar: barView, menu: menu)

        trayView.onTap = { [weak self] in self?.coordinator.send(.userShow) }
        barView.onOpen = { s in
            AppFocus.activate(bundleId: s.focus.origin?.bundleId, pids: s.focus.origin?.pids ?? [])
        }
        let demo = demoPace != nil
        barView.detailsFor = { [weak self] s in demo ? Demo.details(s) : self?.details.cached(s.focus) }
        barView.onSelect = { [weak self] key in self?.select(key) }
        barView.onHide = { [weak self] in self?.coordinator.send(.userHide) }
        details.onUpdate = { [weak self] in self?.redraw() }
        if available {
            showTray()
            PrivateTouchBar.showCloseBox(false)
        }

        source.watch { [weak self] in self?.refresh() }
        refresh()
        coordinator.start()
        // Once a second: turn durations and time-based decay (done -> ready, stale).
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.refresh() }
        RunLoop.main.add(t, forMode: .common)
        tick = t
        if let demoPace { runDemo(demoPace) }
    }

    /// Puts the R on the Control Strip. macOS drops the item once a bar was presented with its id, so it is
    /// registered anew after every minimize (measured 2026-12-29, TCH-01).
    private func showTray() {
        if let old = tray {
            PrivateTouchBar.setControlStripPresence(trayId, false)
            PrivateTouchBar.removeTrayItem(old)
        }
        let item = NSCustomTouchBarItem(identifier: trayId)
        item.view = trayView
        tray = item
        PrivateTouchBar.addTrayItem(item)
        PrivateTouchBar.setControlStripPresence(trayId, true)
    }

    func applicationWillTerminate(_ notification: Notification) {
        Lifecycle.removePid()
        guard PrivateTouchBar.isAvailable else { return }
        PrivateTouchBar.minimize(bar)
        PrivateTouchBar.setControlStripPresence(trayId, false)
    }

    func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier id: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        guard id == mainId else { return nil }
        let item = NSCustomTouchBarItem(identifier: id)
        item.view = barView
        return item
    }

    private func syncToggles() {
        menu.setToggles(keep: coordinator.settings.keepOnTouchBar, popUp: coordinator.settings.popUpOnChange)
    }

    private func refresh() {
        let now = Clock.nowMs()
        let records = source.load(), timing = StatusTiming.standard(bootAtMs: BootClock.epochMs())
        let next = Aggregator.summarize(records, now: now, timing: timing)
        row.update(Aggregator.sessions(records, now: now, timing: timing))
        barView.row = row
        let stateChanged = next.hosts.map(\.state) != snapshot.hosts.map(\.state)
            || next.hosts.map(\.host) != snapshot.hosts.map(\.host)
        if next != snapshot {
            snapshot = next
            menu.update(next)
        }
        // Before start() the coordinator has not presented yet; launch does that.
        if stateChanged, tick != nil { coordinator.send(.stateChanged(mostUrgent: next.mostUrgent)) }
        refreshDetails(records)
        settings.check()
        hooks.check()
        updateAnimation()
        redraw()
        // Info bar, not a resident app (ADR 0007): no live session for 10 minutes ends it.
        if idle.update(isEmpty: next.isEmpty) { NSApp.terminate(nil) }
    }

    private func redraw() {
        barView.clock = (CACurrentMediaTime() - started, Clock.nowMs())
        barView.needsDisplay = true
    }

    /// The 15 fps timer runs only while a host is on the bar; mascots move in every state.
    private func updateAnimation() {
        let animated = !snapshot.isEmpty
        if animated, animation == nil {
            let t = Timer(timeInterval: 1.0 / 15, repeats: true) { [weak self] _ in self?.redraw() }
            RunLoop.main.add(t, forMode: .common)
            animation = t
        } else if !animated, let t = animation {
            t.invalidate()
            animation = nil
        }
    }
}

// MARK: Shown session and its Level 2 details (ADR 0008)

extension AppDelegate {
    /// Puts one demo session after the other into the bar, then quits.
    func runDemo(_ pace: TimeInterval) {
        for i in Demo.cases.indices {
            DispatchQueue.main.asyncAfter(deadline: .now() + pace * Double(i)) { [weak self] in self?.select(Demo.key(i)) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + pace * Double(Demo.cases.count)) { NSApp.terminate(nil) }
    }

    /// What the bar shows, for the smoke test.
    var summary: (connected: Bool, keys: [String]) { (barView.connected, ([row.shown].compactMap { $0 } + row.keys).map(\.key)) }

    func select(_ key: String) {
        row.select(key)
        barView.row = row
        if demoPace == nil, let s = row.shown { details.refresh(s.focus, force: true, now: Clock.nowMs()) }
        redraw()
    }

    /// Reads follow record changes only where their values show: the session in the bar, and a key that needs
    /// the model id for its logo. Plan usage belongs to the account, so any change of the same host counts.
    func refreshDetails(_ records: [SessionRecord]) {
        guard demoPace == nil else { return }
        let now = Clock.nowMs()
        for s in row.keys where ReadRule.needsModel(s.focus) { details.refresh(s.focus, force: false, now: now) }
        guard var shown = row.shown?.focus else { return }
        shown.updatedAt = records.filter { $0.host == shown.host }.map(\.updatedAt).max() ?? shown.updatedAt
        details.refresh(shown, force: false, now: now)
    }
}
