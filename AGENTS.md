---
type: agents
description: Entry guide for people and AI agents who work on the code of Touchbar Rheingold (macOS menu bar app that shows AI coding sessions on the Touch Bar).
profile: A
kind: app
layer: entry
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: "standalone repo, no workspace rules (TCH-07); earlier: hook command as a writer (TCH-05)"
---

# Touchbar Rheingold: guide for the code

Read this file, then `ARCHITECTURE.md`, then the decisions in `adr/`. The README is for users. The code is under the MIT licence; the R is the logo of Kraftreich and is not (`THIRD-PARTY-NOTICES.md`).

## Layout (SwiftPM targets = layers)

- `Sources/TouchbarCore`: rules without side effects: contract, hook events, state, layout, info items, settings, ports. Foundation only.
- `Sources/TouchbarData`: files: records, settings, readers per program. Depends on Core.
- `Sources/TouchbarPlatform`: macOS: the private Touch Bar API (`PrivateTouchBar.swift`, the only file with `dlsym` or `DFR`), app switches, screenshot controls, window focus, processes. Depends on nothing of ours.
- `Sources/TouchbarUI`: drawing: bar, R, Claude mascot, menu. Depends on Core.
- `Sources/TouchbarRheingold`: the start, the wiring and the flags of the binary (`ARCHITECTURE.md` section 11).

Never import upward. Platform and UI meet only through closures wired in the entry.

## Public API

The state contract v1 (`ARCHITECTURE.md` section 9, `contract/v1`): one JSON file per session, written by `hook <host>` of this binary or by the rheingold MCP server, read by the app.

## Rules

- Every source and script file starts with a metadata header in the first 20 lines (`@file`, `@description`, `@layer`, `@depends`); Markdown uses YAML front matter. `// swift-tools-version:` stays on line 1 of `Package.swift`.
- No file over 200 lines; split by responsibility.
- No `pkill`, `killall` or `launchctl` in scripts; the app ends itself (`--quit`).
- A hook prints nothing and ends with 0, whatever it gets.
- No network, no text of a conversation in records, logs or fixtures. Fixtures are written by hand.
- Code taken from another project keeps its notice in the header and stands in `THIRD-PARTY-NOTICES.md`.
- A new module, border or dependency, or a change of the contract, needs a decision in `adr/` first.

## Checks

```sh
scripts/check.sh           # line limit, headers, imports, private API, private paths
scripts/smoke-test.sh      # hook to bar, the whole app without the Touch Bar
scripts/test-touchbar.sh   # the command ./touchbar
scripts/release.sh         # the zip of a release, for Apple silicon and Intel
swift test -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing
```

With Command Line Tools alone the tests do not compile without that plugin path. To try the app beside a running bar set `RHEINGOLD_TOUCHBAR_DIR` to another folder, and do not use `--quit`: it reaches every running copy.
