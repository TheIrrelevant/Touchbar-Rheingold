// ---metadata---
// @file Sources/TouchbarPlatform/PrivateTouchBar.swift
// @description The only file that touches the private DFRFoundation / NSTouchBar system modal API (tray item, Control Strip presence, present, minimize, close box); every call fails soft when a symbol is missing.
// @layer external
// @depends AppKit, ObjectiveC runtime, adr/0003-private-api-adapter.md
// last-updated: 2026-12-29
// last-model: claude-opus-5-6
// last-change: isOff for the smoke test (TCH-07); earlier: full-width placement, the old call as fallback (TCH-01)
// license: the dlsym / class-method call shapes follow nokzon/touchbar-claude, MIT License,
//          Copyright (c) 2026 Janelle Tan; full text in THIRD-PARTY-NOTICES.md
// ---metadata---

import AppKit
import ObjectiveC

public enum PrivateTouchBar {
    private static let dfr = dlopen("/System/Library/PrivateFrameworks/DFRFoundation.framework/DFRFoundation", RTLD_NOW)
    private static let presentSel = NSSelectorFromString("presentSystemModalTouchBar:systemTrayItemIdentifier:")
    private static let presentFullSel = NSSelectorFromString("presentSystemModalTouchBar:placement:systemTrayItemIdentifier:")
    private static let minimizeSel = NSSelectorFromString("minimizeSystemModalTouchBar:")
    private static let traySel = NSSelectorFromString("addSystemTrayItem:")
    private static let untraySel = NSSelectorFromString("removeSystemTrayItem:")

    /// Set before the start to run the app without the Touch Bar (smoke test).
    public static var isOff = false

    /// False when this macOS no longer offers the system modal bar: the app then runs menu-bar-only.
    public static var isAvailable: Bool {
        !isOff && dfr != nil
            && class_getClassMethod(NSTouchBar.self, presentSel) != nil
            && class_getClassMethod(NSTouchBarItem.self, traySel) != nil
    }

    public static func addTrayItem(_ item: NSTouchBarItem) {
        guard let m = class_getClassMethod(NSTouchBarItem.self, traySel) else { return }
        typealias F = @convention(c) (AnyClass, Selector, NSTouchBarItem) -> Void
        unsafeBitCast(method_getImplementation(m), to: F.self)(NSTouchBarItem.self, traySel, item)
    }

    public static func removeTrayItem(_ item: NSTouchBarItem) {
        guard let m = class_getClassMethod(NSTouchBarItem.self, untraySel) else { return }
        typealias F = @convention(c) (AnyClass, Selector, NSTouchBarItem) -> Void
        unsafeBitCast(method_getImplementation(m), to: F.self)(NSTouchBarItem.self, untraySel, item)
    }

    public static func setControlStripPresence(_ id: NSTouchBarItem.Identifier, _ on: Bool) {
        guard let sym = dlsym(dfr, "DFRElementSetControlStripPresenceForIdentifier") else { return }
        typealias F = @convention(c) (CFString, Bool) -> Void
        unsafeBitCast(sym, to: F.self)(id.rawValue as CFString, on)
    }

    public static func showCloseBox(_ on: Bool) {
        guard let sym = dlsym(dfr, "DFRSystemModalShowsCloseBoxWhenFrontMost") else { return }
        typealias F = @convention(c) (Bool) -> Void
        unsafeBitCast(sym, to: F.self)(on)
    }

    /// Full width: covers the Control Strip and shows no close button. Without that call the bar comes up
    /// beside the Control Strip, as before.
    public static func present(_ bar: NSTouchBar, trayId: NSTouchBarItem.Identifier) {
        if let m = class_getClassMethod(NSTouchBar.self, presentFullSel) {
            typealias F = @convention(c) (AnyClass, Selector, NSTouchBar, Int64, NSString) -> Void
            unsafeBitCast(method_getImplementation(m), to: F.self)(NSTouchBar.self, presentFullSel, bar, 1, trayId.rawValue as NSString)
            return
        }
        guard let m = class_getClassMethod(NSTouchBar.self, presentSel) else { return }
        typealias F = @convention(c) (AnyClass, Selector, NSTouchBar, NSString) -> Void
        unsafeBitCast(method_getImplementation(m), to: F.self)(NSTouchBar.self, presentSel, bar, trayId.rawValue as NSString)
    }

    public static func minimize(_ bar: NSTouchBar) {
        guard let m = class_getClassMethod(NSTouchBar.self, minimizeSel) else { return }
        typealias F = @convention(c) (AnyClass, Selector, NSTouchBar) -> Void
        unsafeBitCast(method_getImplementation(m), to: F.self)(NSTouchBar.self, minimizeSel, bar)
    }
}
