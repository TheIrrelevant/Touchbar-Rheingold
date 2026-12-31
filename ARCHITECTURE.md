---
type: architecture
description: Touchbar Rheingold - macOS menu bar app (SwiftPM) that shows live AI coding sessions on the MacBook Pro Touch Bar, fed by a versioned state contract that its own hook command or the rheingold MCP server writes.
profile: A
status: approved
owner: maintainer
last-updated: 2026-12-31
last-model: claude-opus-5-6
last-change: Pi removed; earlier: rewritten for the standalone app (TCH-07)
depends: [adr/, contract/v1/README.md, AGENTS.md]
---

# Touchbar Rheingold Architecture

Names: executable `TouchbarRheingold`, bundle id `com.kraftreich.TouchbarRheingold`, tray item id `com.kraftreich.TouchbarRheingold.tray`.

## 1. Problem and value

Someone runs several AI coding sessions at once, in Claude Code, Codex, Cursor and others. The Touch Bar shows at a glance which session works, waits or is done, how much context and plan usage is left, and jumps to the window that needs an answer.

## 2. Profile, constraints, quality attributes

- **Profile A-small** (UI app, one package). The layers are SwiftPM targets, so the compiler enforces their direction.
- **Hard constraints**
  - macOS 14 or later and a Touch Bar; Command Line Tools are enough, no Xcode project.
  - The Control Strip and a system-wide bar need the private DFRFoundation API (ADR 0003).
  - No network. No text of a conversation is kept or shown.
  - The app never edits the settings of another program (ADR 0012), installs nothing and has no login item (ADR 0007).
  - No `pkill`, `killall` or `launchctl` in scripts: the app ends itself.
  - 200 lines per source, test and script file; a metadata header in the first 20 lines.
- **Quality attributes, ranked:** 1. Correct state (never "ready" while a session waits for an answer). 2. Low cost (one short process per hook event, an idle app near zero). 3. Survives a break of the private API (the menu bar still works). 4. Simplicity (no frameworks).
- **Skipped on purpose:** settings window, DI container, event bus, sandbox and notarisation (built locally, signed ad hoc).

## 3. Context diagram

```mermaid
flowchart LR
  user[User] -- tap --> tb[Touch Bar]
  subgraph hosts[Programs]
    cc[Claude Code] --- cx[Codex] --- cu[Cursor]
  end
  hosts -- hook event on stdin --> hook["TouchbarRheingold hook HOST"]
  rh["rheingold MCP server, optional"] -- writes instead --> dir
  hook -- one JSON per session --> dir[("~/.rheingold/touchbar/v1/sessions")]
  hook -- starts on a prompt --> app
  app["Touchbar Rheingold.app"] -- watches --> dir
  app -- reads ids and numbers --> logs[("session files of the programs")]
  app -- reads --> ini[("settings.ini, icons")]
  app -- private DFRFoundation --> tb
  app -- brings to the front --> win[Terminal or editor]
```

## 4. Layer diagram

```mermaid
flowchart TB
  App[TouchbarRheingold - entry] --> UI[TouchbarUI - frontend]
  App --> Platform[TouchbarPlatform - external and infra]
  App --> Data[TouchbarData - data and infra]
  UI --> Core[TouchbarCore - business and shared]
  Data --> Core
  App --> Core
```

| Layer | SwiftPM target | May import |
|---|---|---|
| entry | `TouchbarRheingold` (executable) | all targets, AppKit; the only place that wires them |
| frontend | `TouchbarUI` | `TouchbarCore`, AppKit, QuartzCore |
| business and shared | `TouchbarCore` | Foundation only |
| data and infra | `TouchbarData` | `TouchbarCore`, Foundation, SQLite3 |
| external and infra | `TouchbarPlatform` | AppKit, ObjectiveC runtime; no target of ours |

On macOS every target can `import AppKit` without declaring it, so `scripts/check.sh` looks at the imports per target.

## 5. Modules and boundaries

| Module | Folder | Responsibility | Public API |
|---|---|---|---|
| contract | Core `Contract/` | read and write a v1 session record | `SessionRecord`, `HostId`, `Phase`, `ContractV1.decode`, `ContractV1.encode` |
| hook | Core `Hook/` | from a hook event to the next record; when a prompt starts the app; the entries a user adds to a program | `HookEvent`, `HookRecord`, `HookSnippet` |
| status | Core `Status/` | state per session from records and time; which session fills the bar and which are keys | `MascotState`, `HostSummary`, `Snapshot`, `Aggregator`, `SessionRow` |
| bar | Core `Bar/` | when to show or hide, widths and touches, idle quit | `BarPolicy`, `BarLayout`, `IdleClock` |
| details | Core `Details/` | model, context, limits as values; model names and families; the info items and how they share the room; when to read | `HostDetails`, `UsageWindow`, `ModelTitle`, `ModelFamily`, `InfoItem`, `ReadRule` |
| settings | Core `Settings/` | settings.ini over the shipped defaults | `IniFile`, `ModelSettings` |
| glyph | Core `Glyph/` | the outline of the R as data | `GlyphPath` |
| ports | Core `Ports/` | interfaces the app needs | `SessionSource`, `HostReader` |
| records | Data `SessionDirectory.swift`, `DirectoryWatcher.swift`, `RecordStore.swift` | the app reads and watches the folder; the hook command writes it | `SessionDirectory`, `RecordStore` |
| settings files | Data `SettingsStore.swift` | creates settings.ini and the icon folder once, notices changes | `SettingsStore` |
| host readers | Data `Readers/` | model, context and limits per program, from the end of its session file (ADR 0008) | one `HostReader` per program |
| private Touch Bar | Platform `PrivateTouchBar.swift` | the only file with `dlopen`, `dlsym`, `NSSelectorFromString` (ADR 0003) | `present`, `minimize`, `addTrayItem`, `isAvailable` |
| system | Platform `AppActivation.swift`, `ScreenshotWatcher.swift`, `AppFocus.swift`, `BootClock.swift`, `HookProcess.swift` | app switches, screenshot controls, jump to a window, boot time, parents of the hook and start of the app | closures and small enums |
| bar view | UI `Bar/` | draws the bar, reports taps | `BarView`, `InfoStrip`, `ModelIcons` |
| tray | UI `Tray/` | the R in the Control Strip and the menu bar | `RTrayView` |
| Claude mascot | UI `Mascots/Claude/` | the animated mascot, a port of nokzon/touchbar-claude (MIT) | `ClaudeMascot` |
| menu | UI `Menu/` | menu of the R in the menu bar | `StatusMenu` |
| app | entry | wiring, timers, pid file, flags of the binary | - |

## 6. Dependency graph

```mermaid
flowchart LR
  TouchbarRheingold --> TouchbarUI
  TouchbarRheingold --> TouchbarData
  TouchbarRheingold --> TouchbarPlatform
  TouchbarRheingold --> TouchbarCore
  TouchbarUI --> TouchbarCore
  TouchbarData --> TouchbarCore
```

No cycles. Platform knows nothing of ours: the entry hands it the bar and the tray item, and gives the UI plain closures, so the UI never sees the private API.

## 7. Folder tree

```
touchbar                    the command for users: build, start, stop, demo, hooks
README.md                   for users
AGENTS.md                   for people and agents who work on the code
ARCHITECTURE.md             this file
LICENSE
THIRD-PARTY-NOTICES.md
Package.swift               five targets, two test targets
adr/                        decisions
assets/                     pictures of the README
contract/v1/                state contract: README.md and fixtures
Resources/
  Info.plist
  r-glyph.json              the R
  settings.default.ini      shipped settings
  icons/                    logos of the model families
Sources/
  TouchbarCore/             Bar, Contract, Details, Glyph, Hook, Ports, Settings, Status
  TouchbarData/             records, settings files, Readers
  TouchbarPlatform/
  TouchbarUI/               Bar, Mascots, Menu, Tray
  TouchbarRheingold/        entry
Tests/
  TouchbarCoreTests/
  TouchbarDataTests/        with Fixtures, written by hand
scripts/
  bundle.sh                 builds build/Touchbar Rheingold.app
  assemble.sh               puts binary and resources into the bundle, signs it
  release.sh                the zip of a release, for Apple silicon and Intel
  check.sh                  line limit, headers, imports, private API, private paths
  smoke-test.sh             hook to bar, the whole app without the Touch Bar
  test-touchbar.sh          tests of ./touchbar
  extract-glyph.swift       for development: outline of one letter from a font file
```

One type per file where it makes sense, PascalCase, a `//` metadata header (`@file`, `@description`, `@layer`, `@depends`).

## 8. Contracts and plugin points

| Contract or port | Implemented by | Test |
|---|---|---|
| state contract v1 (files) | written by `RecordStore` or the rheingold MCP server, read by `SessionDirectory` | `contract/v1/fixtures`, both directions |
| `SessionSource` | `SessionDirectory`, `Demo` | `SessionDirectoryTests` |
| `HostReader` | one per program in `Readers/` | session files written by hand in `Fixtures/` |

`makeHostReaders()` in `Plugins.swift` is a static list, one line per program: claude, codex, cursor, agy. Without its line a program keeps its state, its session shows only the folder.

## 9. State and data: the state contract v1

- **Location:** `~/.rheingold/touchbar/v1/sessions/<host>.<session>.json`; `RHEINGOLD_TOUCHBAR_DIR` replaces the base folder. `<host>` is `claude`, `codex`, `cursor` or `agy` (Antigravity); `<session>` is the session id reduced to `[A-Za-z0-9_-]`, 96 characters at most.
- **One writer per session:** the hook command of this app or the rheingold MCP server, not both (ADR 0006).
- **Write:** the whole file, replaced atomically. The previous record is read first, to keep `turnStartedAt` and `phaseSince`.
- **Versions:** `v1` in the path and `"v": 1` in the record. Inside v1 only optional fields are added; readers skip unknown fields and treat an unknown phase as `idle`.
- **Times:** epoch milliseconds. A record holds facts, never what the bar makes of them.

| Field | Type | Always there | Meaning |
|---|---|---|---|
| `v` | int | yes | `1` |
| `host` | string | yes | the program, from the hook command, not guessed |
| `session` | string | yes | session id as the program gives it |
| `cwd` | string | yes | folder of the last event |
| `phase` | string | yes | `idle` (started), `working`, `waiting` (permission asked), `stopped` (turn ended) |
| `phaseSince` | int | yes | start of the phase; the same phase again keeps it |
| `turnStartedAt` | int or null | yes | the last prompt |
| `updatedAt` | int | yes | the last event of any kind |
| `tool` | string or null | no | the last tool |
| `child` | bool | no | started by another agent: never takes the bar, never "needs you". This app always writes `false` |
| `inWorkspace` | bool | no | for the rheingold server; not used here |
| `origin` | object | no | `bundleId` and `pids` of the program, from the first event, for the jump to its window |
| `transcript` | string | no | path of the session file |
| `model` | string | no | model id, when the program names it on every event |

| Event | Phase | Also |
|---|---|---|
| SessionStart | `idle` | keeps a record that is there |
| prompt | `working` | `turnStartedAt` now, `tool` null; starts the app |
| before and after a tool | `working` | `tool` |
| permission asked | `waiting` | - |
| Stop | `stopped` | - |
| SessionEnd | record removed | - |

Events per program: `HookSnippet`; the names it accepts: `HookEvent`. Cursor has no event for a permission, so it never shows "needs you". Claude Code names its model at the start only, so its model comes from the transcript.

**What the app makes of it** (`Aggregator`, pure):

- `idle` is ready, `working` is working, `waiting` is needs you.
- `stopped` is done for the first minute, after two seconds (a turn that goes on at once does not flash), then ready.
- `working` without an event for 20 minutes counts as ready.
- A record is ignored after 12 hours, when it is older than the last boot, for Codex after 30 minutes without an event, for Antigravity after 3 minutes unless it works (ADR 0010). The hook command removes such records when a new session begins; the app never removes any.

**Not connected:** the folder `v1/sessions` does not exist. The first record makes it, the app never does. The bar then says "Hooks not connected".

Beside the records: `settings.ini` and `icons/` (ADR 0011), `app.pid`, `.started` (last start by a hook), `v1/usage/agy.json` (plan usage of Antigravity, written by the rheingold server only).

## 10. Key flows

1. **Full width.** The bar covers the whole Touch Bar, Control Strip included. Its last 52 points are the R: a tap hides the bar and the system buttons are back. The R in the Control Strip shows it again.
2. **App switch.** `AppActivation` -> `BarPolicy` -> the bar comes up again while "Keep on Touch Bar" is on, 0.15 s later, so that the app in front has set its own bar first.
3. **State change.** A record changes -> `SessionDirectory` -> `Aggregator` -> `SessionRow` -> the bar is drawn. Without "Keep on Touch Bar" it pops up when "Pop up on change" is on.
4. **Needs you.** The waiting session takes the bar and its title blinks; if another one was picked by a tap, that one stays and the key of the waiting one blinks.
5. **Screenshot.** While the screenshot controls are on the screen the bar steps aside.
6. **First start.** Hook on a prompt -> no running app in `app.pid`, no start within the last 10 s -> `open -g` of the bundle the binary lies in.

### Bar layout

`[mark] Claude Opus 5.6 - working | EFFORT | CONTEXT | 5H | WEEK | SESSION      [key] [key] [R]`

- One session fills the bar, the others are keys left of the R: five at most, the fifth becomes "+n" when there are more. Keys keep the order in which the app first saw them.
- Mark: the Claude mascot for every session on a Claude model, else the icon that settings.ini names, else none.
- Title: name of the model, or of the program while the model is unknown, and the state.
- Info items: in full while there is room; then names are cut, the reset time goes, the gauges go, the last item goes.
- A tap on a key puts its session into the bar until it ends; a tap on the title or the items jumps to its window.

## 11. Build, start, quit

- **For users:** `./touchbar build | start | stop | demo | hooks`. It finds a running bar by `app.pid` and ends it with `--quit`.
- **Build:** `scripts/bundle.sh` asks a running copy to quit, builds with SwiftPM, puts the bundle together and signs it ad hoc. It links settings.ini and icons into the folder.
- **Quit:** `--quit` posts a distributed notification; every running copy ends itself. Without a live session the app quits after 10 minutes, the next prompt starts it again.
- **Flags of the binary:** `hook <host>`, `hooks [host]`, `--quit`, `--demo [seconds]`, `--render <file.png>` (the bar as a picture, one row per case), `--self-test [folder]` (records and details as text), `--smoke` (the whole app without the Touch Bar for 1.5 s).
- **Pictures of the real bar:** `--demo` and `screencapture -b`.

## 12. Cross-cutting

- **Errors:** nothing is thrown across targets; an adapter returns nil or nothing. A hook ends with 0 and prints nothing on any input. Without the private API the app runs in the menu bar only and says so there.
- **Privacy:** records hold ids, paths, times and names of tools. Session files are read from their end, on a record change or a tap, never by the redraw timer; only ids and numbers are kept. The screenshot check reads owners of windows, no titles or contents.
- **Energy:** 15 pictures a second only while a session is on the bar.
- **Third-party code:** `THIRD-PARTY-NOTICES.md`; ported files name their origin in the header.

## 13. Decisions

| # | Title | Date |
|---|---|---|
| 0001 | New app, not a fork | 2026-12-05 |
| 0002 | State contract v1 | 2026-12-05 |
| 0003 | Private Touch Bar API in one adapter | 2026-12-05 |
| 0004 | SwiftPM and a bundle script | 2026-12-05 |
| 0005 | The R as a vector outline | 2026-12-05 |
| 0006 | One writer per session | 2026-12-05 |
| 0007 | No install | 2026-12-05 |
| 0008 | Details from the session files of the programs | 2026-12-06 |
| 0009 | An own public repo | 2026-12-29 |
| 0010 | Antigravity, and when a session counts as closed | 2026-12-10 |
| 0011 | settings.ini and icon files | 2026-12-29 |
| 0012 | The binary is the hook command | 2026-12-29 |

## 14. Enforcement and tests

- `scripts/check.sh`: line limit, metadata headers, imports per target, private API in one file, no home paths and no e-mail addresses.
- **Unit** (Swift Testing, no AppKit): contract in both directions, hook events, state rules, row, layout, info items, settings, model names and windows.
- **Data:** records, settings files and readers on temporary folders and fixtures.
- **Whole app:** `scripts/smoke-test.sh`, from the hook command to what the bar shows.
- **Command:** `scripts/test-touchbar.sh` with a made-up app.
- **By hand:** the R opens the bar; an app switch keeps it; a permission question turns the session to needs you and a tap jumps to its window.
