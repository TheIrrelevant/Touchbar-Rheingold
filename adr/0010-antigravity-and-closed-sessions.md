---
type: adr
description: Antigravity (agy) as a fifth program, and the rules after which a session without an end event counts as closed.
status: approved
date: 2026-12-10
owner: maintainer
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: shortened to what holds for this repo (TCH-07)
depends: [../ARCHITECTURE.md]
---

# 0010. Antigravity, and when a session counts as closed

## Context

Not every program tells when a session ends. Without a rule such sessions stay on the bar for hours.

## Decision

- **Host `agy`** (Antigravity) is part of contract v1. It has no event for a permission, so it never shows "needs you". Its records come from the rheingold server.
- **Antigravity sends no end:** a session that does not work and has no event for 3 minutes is closed.
- **Codex** runs agents of its own under `~/.codex`: they are never recorded or shown. Any Codex session without an event for 30 minutes is closed, working or not.
- **Boot:** a record older than the last start of the Mac is closed. The time comes from `kern.boottime`, not from the uptime, which stands still during sleep.
- **Everything else** is closed after 12 hours without an event.
- The logo of Gemini is coloured by the line of the model: hydrogen blue, carbon grey, neon green, others violet.

## Consequences

- The app hides closed sessions at once; the hook command removes their records when a new session begins.
- A session that is still open but was quiet for longer comes back with its next event.
