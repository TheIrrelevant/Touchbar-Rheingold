---
type: adr
description: The app lives in its own public repo and works without the rheingold MCP server; the server is one possible writer of its records.
status: approved
date: 2026-12-29
owner: maintainer
last-updated: 2026-12-31
last-model: claude-opus-5-6
last-change: Pi removed; earlier: shortened to what holds for this repo (TCH-07)
depends: [../ARCHITECTURE.md]
---

# 0009. An own public repo

## Context

The app began as a package of the rheingold MCP server, which wrote its records and started it. People without that server could not use it.

## Decision

- The repo `Touchbar-Rheingold` is the source of the app, with its own licence and README.
- The app needs no other part: it has its own hook command (ADR 0012).
- The state contract v1 is defined here (`contract/v1`). The rheingold server writes the same format.

## Consequences

- A change of the contract has to be made in both writers; inside v1 only optional fields are added (ADR 0002).
- Antigravity is recorded only by the rheingold server so far.
