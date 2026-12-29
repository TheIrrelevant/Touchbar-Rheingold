---
type: adr
description: One JSON file per session in a versioned folder, neutral to the program; the hook writes facts, the app reads and derives the state.
status: approved
date: 2026-12-05
owner: maintainer
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: shortened to what holds for this repo (TCH-07)
depends: [../ARCHITECTURE.md]
---

# 0002. State contract v1

## Context

Hooks are short processes that run in parallel, for several programs and sessions. The app has to see their state without a connection to them.

## Options

1. One file with all sessions: hooks race for it and need a lock.
2. One JSON file per session in a versioned folder: each is replaced atomically, no lock.
3. A socket to the app: live, but a hook fails while the app is not running.

## Decision

Option 2: `~/.rheingold/touchbar/v1/sessions/<host>.<session>.json`. Fields, events and reader rules: `ARCHITECTURE.md` section 9.

- The writer stores facts (`phase` and times). What ages (done to ready, stuck work) is computed by the reader.
- The version stands in the path and in the record. Inside v1 only optional fields are added; a break gets a `v2` folder.
- Records hold paths and ids, never text of a prompt.
- Fixtures in `contract/v1` test both directions.

## Consequences

- Other tools can write or read the same files; the rheingold MCP server does.
- A reader skips records of a host it does not know.
