---
type: adr
description: All private DFRFoundation and NSTouchBar calls live in one file; the app keeps running in the menu bar when they are missing.
status: approved
date: 2026-12-05
owner: maintainer
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: shortened to what holds for this repo (TCH-07)
depends: [../ARCHITECTURE.md]
---

# 0003. Private Touch Bar API in one adapter

## Context

An item in the Control Strip and a bar over every app are possible only through private API of macOS (functions of DFRFoundation, class methods of `NSTouchBar` and `NSTouchBarItem`). Any update of macOS can change it.

## Options

1. Call it where it is needed: a break spreads through the UI.
2. One file in its own target, closures for the rest.
3. A protocol in Core: it would carry AppKit types into a target that is Foundation only.

## Decision

Option 2. `PrivateTouchBar.swift` is the only file with `dlopen`, `dlsym`, `NSSelectorFromString` or `DFR`; `scripts/check.sh` looks for them. Every call checks its symbol and does nothing without it. When to show the bar is decided in Core (`BarPolicy`).

## Consequences

- A break touches one file, and the menu bar still works.
- The adapter itself can be tested only by hand.
- Measured on 2026-12-29: placement 1 of the modal bar covers the full width without a close button; macOS drops the tray item once a bar was shown with its id, so it is registered again after every hide.
