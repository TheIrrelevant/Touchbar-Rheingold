---
type: adr
description: The app binary is the hook command that writes the state contract v1; the user connects it by hand from shown entries, and the bar says so when no hook is connected.
status: approved
date: 2026-12-29
owner: maintainer
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: shortened to what holds for this repo (TCH-07)
depends: [../ARCHITECTURE.md]
---

# 0012. The binary is the hook command

## Context

Someone who has only this app needs a writer for the records. It must not slow down or stop an agent, and the app should not touch the settings of other programs.

## Options

1. A script beside the app: one more runtime, and the rules in a second place.
2. The app binary itself: `TouchbarRheingold hook <host>` reads the event from stdin, writes the record and ends.
3. The app adds its hooks to the settings of the programs: comfortable, but it changes files of others.

## Decision

Option 2, connected by hand.

- The rules are pure Core code (`HookEvent`, `HookRecord`), tested against the contract fixtures.
- The hook prints nothing, ends with 0 on any input, keeps no text, uses no network.
- `./touchbar hooks` prints the entries per program with the path of the binary, the menu "Connect hooks" copies them.
- As long as no hook ever wrote a record the bar says "Hooks not connected".
- Claude Code, Codex and Cursor have a hook command. Claude Code and Codex were seen working on 2026-12-29.

## Consequences

- One hook takes about 13 ms (median of 20 runs).
- The entries hold an absolute path; after the folder is moved they have to be printed again.
