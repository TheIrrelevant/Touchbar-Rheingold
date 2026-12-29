---
type: contract
description: State contract v1 of Touchbar Rheingold - example records that both directions are tested against.
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: this repo owns the contract (TCH-07)
---

# State contract v1

One JSON file per session in `~/.rheingold/touchbar/v1/sessions/`. Fields, events and rules: `ARCHITECTURE.md` section 9.

| Fixture | Shows |
|---|---|
| `working.json` | Claude Code, a prompt and a tool |
| `waiting.json` | Codex asks for a permission |
| `cursor-model.json` | Cursor, a finished turn with its model |
| `stopped-child.json` | a session another agent started |

`HookRecordTests` makes these records from events, `SessionDirectoryTests` reads them. Another writer, such as the rheingold MCP server, has to give the same fields. Inside v1 only optional fields are added.
