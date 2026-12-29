---
type: adr
description: One text file, settings.ini, says per model which icon it has and which info items the bar shows (active) or not (passive); icons are files in a folder beside it. No settings window.
status: approved
date: 2026-12-29
owner: maintainer
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: context without names (TCH-07)
depends: [../ARCHITECTURE.md, 0008-level-2-host-readers.md, 0009-own-public-repo.md]
---

# 0011. settings.ini

## Context

What the bar shows has to be easy to change, for models nobody knows yet too: a small text file with an icon folder instead of a settings window.

macOS asks for permission when an app reads files under Desktop or Documents, and a build signed ad hoc counts as a new app each time. `~/.rheingold/touchbar`, the home of the records, needs no permission.

## Options

1. **The app reads the file in the folder of the repo.** Literal, but the permission question after every build.
2. **The file is copied into the bundle.** No question, but every change needs a build.
3. **The file lives in `~/.rheingold/touchbar`, the folder of the repo shows it through a link.** One file, seen in the main folder, read live, no question.

## Decision

Option 3.

- The repo ships `Resources/settings.default.ini` and `Resources/icons/*.svg`; `bundle.sh` puts both into the bundle.
- At start the app copies them to `~/.rheingold/touchbar/settings.ini` and `~/.rheingold/touchbar/icons/` when they are missing; it never overwrites a file of the user.
- `bundle.sh` links `settings.ini` and `icons` in the folder of the repo to them (not in git).
- The app looks at the modification time once a second; a saved change shows at once.
- Format: sections `[default]` and one per model. Keys: `match` (words of a model id, comma separated; several words in one entry must all occur), `name`, `icon` (file in the icon folder, or `mascot`), `color` (for one-colour SVGs), `active`, `passive` (items in order, at most seven). A key left out falls back to `[default]`.
- The file of the user lies over the shipped one, key by key, so new models of a later version and a broken file both work.
- A section with `match` wins, in file order; else the section named like the family of the model (`ModelFamily`).
- Core parses (`IniFile`, `ModelSettings`), pure. A line that says nothing known is skipped and named in the menu; a broken file never stops the bar.

## Consequences

- A new model needs three lines and an icon, no build.
- The format is a contract: keys are added, not renamed.
