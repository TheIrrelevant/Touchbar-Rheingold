---
type: adr
description: The R in the Control Strip is the Kraftreich logo as an outline in one JSON file; no font file ships.
status: approved
date: 2026-12-05
owner: maintainer
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: shortened to what holds for this repo (TCH-07)
depends: [../ARCHITECTURE.md]
---

# 0005. The R as a vector outline

## Context

The R is the logo of Kraftreich, drawn from the typeface Warbler. It has to be crisp at 30 points, and no font file may be part of the app.

## Options

1. Ship the font and draw text: needs the font file.
2. A picture: not crisp at every size.
3. The outline once as path data.

## Decision

Option 3. `Resources/r-glyph.json` holds the outline, `GlyphPath` reads it, `RTrayView` draws it. Without the file the app draws a serif R of the system. `scripts/extract-glyph.swift` makes such a file from one letter of a font on the own Mac.

## Consequences

- One file to replace for another letter.
- The R is not free for other use: the MIT licence of the repo does not cover it (`THIRD-PARTY-NOTICES.md`).
