---
type: adr
description: Touchbar Rheingold is a new app in layers; nokzon/touchbar-claude is a reference and the source of a few ported files.
status: approved
date: 2026-12-05
owner: maintainer
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: shortened to what holds for this repo (TCH-07)
depends: [../ARCHITECTURE.md]
---

# 0001. New app, not a fork

## Context

nokzon/touchbar-claude (MIT) shows Claude Code on the Touch Bar: three files, one program, one mood for all sessions, no tests. This app has to show several programs, several sessions and any model.

## Options

1. Fork and patch: fast at first, but the state format knows only Claude, and every update of the original conflicts.
2. Feed the original from own hooks: no Swift work, but still one mood for everything.
3. A new app, with the original as a reference.

## Decision

Option 3. Ported parts (calls of the private API, Claude mascot, look of the info items) keep the MIT notice in their header and stand in `THIRD-PARTY-NOTICES.md`.

## Consequences

- State per session, tests without AppKit, a contract other tools can use.
- Quirks of the private API have to be learned again.
