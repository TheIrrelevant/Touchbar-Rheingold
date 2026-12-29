---
type: adr
description: The app is not installed and has no login item; a prompt starts it, and it quits itself when no session is live.
status: approved
date: 2026-12-05
owner: maintainer
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: shortened to what holds for this repo (TCH-07)
depends: [../ARCHITECTURE.md]
---

# 0007. No install

## Context

The bar matters only while agents work. An installed app with a login item would run all day and need an uninstaller.

## Decision

- The bundle stays in `build/`. A release offers the same app as a zip for those who do not build; there is no installer and no login item either way.
- A prompt starts it with `open -g` when `app.pid` names no running copy, at most once in 10 seconds.
- After 10 minutes without a live session it quits itself.
- `--quit` posts a distributed notification and every running copy ends itself. No kill, no `launchctl`.

## Consequences

- Nothing on the Touch Bar while no agent works.
- Removing it means deleting the folder, `~/.rheingold/touchbar` and the hook entries.
- After the folder is moved the hook entries have to be printed again.
