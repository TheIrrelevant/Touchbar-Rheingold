---
type: adr
description: Model, context and plan usage come from the session files the programs keep anyway, one reader per program, read from the end; ids and numbers only.
status: approved
date: 2026-12-06
owner: maintainer
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: shortened to what holds for this repo (TCH-07)
depends: [../ARCHITECTURE.md]
---

# 0008. Details from the session files of the programs

## Context

Hooks do not tell how full the context is or how much of the plan is used. The programs write it into their own files.

## Options

1. The hook reads these files: slow, on every event.
2. A reader per program in the app, only for what the bar shows.
3. A helper process: one more part to run.

## Decision

Option 2: the port `HostReader` in Core, one reader per program in Data `Readers/`.

| Program | Source | Gives |
|---|---|---|
| Claude Code | session transcript; `~/.claude/usage-snapshot.json` | model, effort, context; plan usage |
| Codex | session file under `~/.codex/sessions` | model, effort, context with its window, plan usage |
| Pi | session file and model list under `~/.pi/agent` | model, effort, context with its window |
| Cursor | its state database, read only, four fields of one session by key | model, context with its window |
| Antigravity | session log; usage file of the rheingold server | model, effort, context; plan usage |

- **From the end:** the last 256 KB first, more only when nothing is found (1 MB, 4 MB), later only what is new.
- **When:** the session in the bar, when a record of its program changes; a key whose model is not known yet; both at most every 5 seconds. A tap reads at once. The redraw timer never reads.
- **Off the main queue**, one at a time (`DetailsLoader`).
- **Window of Claude models:** not in the transcript, so it follows the model id (`ClaudeModel`).

## Consequences

- These formats are private to the programs. When one changes, a reader returns nothing for that field and its test fails first.
- No text of a conversation is kept, shown or copied into fixtures.
