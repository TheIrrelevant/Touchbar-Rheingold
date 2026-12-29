---
type: adr
description: A session has exactly one writer of its record - the hook command of this app or the rheingold MCP server, never both.
status: approved
date: 2026-12-05
owner: maintainer
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: shortened to what holds for this repo (TCH-07)
depends: [../ARCHITECTURE.md]
---

# 0006. One writer per session

## Context

The rheingold MCP server records sessions in its own hooks. This app has a hook command too (ADR 0012). If both run for one session they write the same file in turn, and both start a bar.

## Decision

The user connects one of the two; the README says so. The hook command drops events of Claude Code hooks that Cursor runs (`cursor_version` in the event), because the hook of Cursor already records that session.

## Consequences

- No lock and no detection of another writer in the app.
- With both connected the state stays right, but either bar can be the one that starts.
