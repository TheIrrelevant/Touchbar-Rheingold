<!-- ---metadata---
type: readme
description: Touchbar Rheingold - what it shows, how to download or build, start and connect it, its settings, what it reads, how to remove it, licence and marks.
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: download of the release, MIT licence, header out of sight on GitHub
-->

# Touchbar Rheingold

**Your AI coding sessions on the MacBook Pro Touch Bar.** See which model runs, whether it works, waits for you or is done, and how much context and plan usage is left. For Claude Code, Codex and Cursor.

[![Release](https://img.shields.io/github/v/release/TheIrrelevant/Touchbar-Rheingold)](https://github.com/TheIrrelevant/Touchbar-Rheingold/releases/latest)
[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)
![macOS 14 or later](https://img.shields.io/badge/macOS-14%2B-lightgrey)

![The bar with a Claude session and four other sessions beside the R](assets/bar.png)

- **One look instead of switching windows:** the session that needs you blinks, a tap jumps to its window.
- **Many models at once:** Claude, GPT, Gemini, DeepSeek, Kimi, Grok and more, each with its logo.
- **Private:** it reads ids and numbers from files on your Mac and sends nothing over the network.
- **Light:** no Dock icon and no login item; it starts with your first prompt and quits when no session is left.

[Start](#start) · [Many models at once](#many-models-at-once) · [Settings](#settings) · [What it reads](#what-it-reads) · [Remove](#remove) · [Licence](#licence)

## What the bar shows

From left to right:

- **Logo, model and state** of the session in the bar: `ready`, `working`, `needs you`, `done`. Claude has its animated mascot.
- **Effort, context, 5-hour and weekly plan usage, folder.** Gauges turn from green to amber at 60 % and to red at 85 %.
- **One key per other open session**, with the logo of its model. Up to five; with more, the last key says `+n`.
- **R** hides the bar, so volume, mute and the other system buttons are back. The R in the Control Strip brings it up again.

## Start

You need a MacBook Pro with a Touch Bar and macOS 14 or later.

### Download

1. Get `Touchbar-Rheingold-<version>.zip` from the [latest release](https://github.com/TheIrrelevant/Touchbar-Rheingold/releases/latest) and unpack it.
2. Move `Touchbar Rheingold.app` to your Applications folder. Do this first: the hook entries hold its path.
3. Open it. The app is not notarized by Apple, so macOS stops it the first time: go to System Settings > Privacy & Security and choose "Open Anyway".

If you would rather not open an app Apple has not checked, build it yourself.

### Or build it yourself

You need Swift (`xcode-select --install` is enough, no Xcode).

```sh
git clone https://github.com/TheIrrelevant/Touchbar-Rheingold.git && cd Touchbar-Rheingold
./touchbar build
./touchbar start
```

Until a program is connected the bar says "Hooks not connected".

### Connect your programs

The R in the menu bar has a menu "Connect hooks" that copies the entries for your program. Add them to its settings file, beside the hooks that are already there. If you built the app, `./touchbar hooks` prints them too. The app never changes these files itself.

| Program | File | State |
|---|---|---|
| Claude Code | `~/.claude/settings.json` | tried |
| Codex | `~/.codex/hooks.json`, then allow them once with `/hooks` | tried |
| Cursor | `~/.cursor/hooks.json` | prepared, not tried yet |

New sessions show up from then on. A prompt also starts the bar when it is not running, and without a session it quits by itself after 10 minutes. The entries hold the path of the app: after moving it, copy them again.

If you use the [Rheingold](https://github.com/TheIrrelevant/Rheingold-MCP-System) MCP server, it already records your sessions, also those of Pi and Antigravity. Use one of the two, not both.

### All commands

For the app you built yourself:

| Command | What it does |
|---|---|
| `./touchbar build` | builds the app into `build/`; run it again after an update |
| `./touchbar start` | shows the bar |
| `./touchbar stop` | quits it |
| `./touchbar demo 4` | five made-up sessions on the Touch Bar, 4 seconds each |
| `./touchbar hooks codex` | the entries of one program only |

## Many models at once

Five sessions on five models, each one in the bar in turn (pictures from a real Touch Bar, made-up session data, `./touchbar demo`):

![Five rows: Claude, GPT, Gemini, DeepSeek and Kimi in the bar, the others as keys](assets/five-models.png)

- **Tap a key** and its session moves into the bar and stays there until you tap another one or it ends.
- **Tap the session in the bar** to jump to its window.
- **A session that needs you** takes the bar by itself and its title blinks. When you have picked another session with a tap, that one stays and the key of the waiting one blinks in orange.

![A GPT session that needs you](assets/needs-you.png)

The bar makes room by itself: with few sessions everything stands in full; with many, long folder names are cut first, then the reset time goes, then the gauges of the plan usage.

### Models

The logo follows the model, not the program it runs in: a DeepSeek model in Codex shows the DeepSeek logo, a Claude model in Cursor the Claude mascot.

| Logo | Model ids, for example |
|---|---|
| Claude mascot | `claude-opus-5-6`, `claude/haiku` |
| OpenAI | `gpt-6.3-astra`, `openai/gpt-6-luna`, `o3` |
| Gemini, coloured by family | `gemini-4-neon-high` |
| Google | `google/gemma-4-31b-it` |
| DeepSeek | `deepseek/deepseek-v4.1-flash` |
| Nvidia | `nvidia/nemotron-3-ultra` |
| Kimi | `moonshotai/kimi-k2.7-code` |
| Cursor | `composer-2.5` |
| Grok, Qwen, GLM, Mistral, Meta, MiniMax | `grok-4.7`, `qwen-4`, `z-ai/glm-5`, `devstral`, `llama-4`, `minimax-m3` |

A model the bar does not know shows its name without a logo, until you give it one in the settings.

## Settings

One text file, `settings.ini`, says what the bar shows per model. Save it and the bar changes within a second or two, no restart. The app creates it at the first start; the menu of the R in the menu bar shows it in Finder.

```ini
[default]
active  = effort, context, 5h, weekly, session
passive = branch, age

[claude]
icon    = mascot
active  = context, 5h, session
passive = effort, weekly, branch, age
```

- **`active`** is shown, in this order; **`passive`** is not. Move a word from one line to the other. The seven words: `effort`, `context`, `5h`, `weekly`, `session` (folder), `branch`, `age`.
- **`[default]`** counts for every model; the section of a model only needs the lines that differ.

The same session with all seven active, and with the three of the example:

![Two rows: seven info items, then three](assets/settings.png)

### Your own model

Put an icon (SVG or PNG) into the `icons` folder beside `settings.ini` and add a section:

```ini
[my-model]
match = my-model          ; words of the model id; several ways with a comma: qwen coder, qwq
name  = My Model          ; optional, else the name comes from the model id
icon  = my-model.svg
color = #FF8800           ; optional, for one-colour SVG files
```

The shipped sections are `claude`, `openai`, `gemini`, `gemma`, `deepseek`, `nvidia`, `kimi`, `cursor`, `grok`, `qwen`, `glm`, `mistral`, `meta` and `minimax`; write one of them into your file to change its icon, name or items. What the app does not understand it skips, and the menu names the line.

Both live in `~/.rheingold/touchbar`; `./touchbar build` puts links to them into the folder of the repo.

## What it reads

The hook writes one small file per session to `~/.rheingold/touchbar`: session id, folder, state, name of the tool in use, times, model, the path of the transcript and the app the session runs in. It is removed when the session ends. For the numbers in the bar the app looks into the files your programs keep anyway:

| Program | Model and context | Plan usage |
|---|---|---|
| Claude Code | session transcript | `~/.claude/usage-snapshot.json`, see below |
| Codex | session file | session file |
| Cursor | local state database | - |

It takes ids and numbers only, never the text of a conversation, and sends nothing over the network. A value a program does not give is left out.

**Plan usage of Claude:** Claude Code hands it only to a status line script. If yours saves it as `~/.claude/usage-snapshot.json`, the bar shows it:

```json
{"at": 1798548000, "rate_limits": {"five_hour": {"used_percentage": 44, "resets_at": 1798555800}, "seven_day": {"used_percentage": 35, "resets_at": 1798900000}}}
```

## Remove

1. Quit it in the menu of the R, or with `./touchbar stop`.
2. Take the entries out of the settings files of your programs.
3. Delete the app or the folder of the repo, and `~/.rheingold/touchbar`.

Nothing else is installed, there is no login item.

## Licence

[MIT](LICENSE), copyright 2026 Kraftreich: use it, change it and pass it on, as long as the notice stays with it.

Code from [nokzon/touchbar-claude](https://github.com/nokzon/touchbar-claude) and logo files from [lobehub/lobe-icons](https://github.com/lobehub/lobe-icons) are under their own MIT licences ([THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)).

The R (`Resources/r-glyph.json`) is the logo of Kraftreich and not part of the MIT licence. In a version of your own delete that file, and the app draws a plain R.

### The logos

The logos show which AI model a session runs on, nothing else. Touchbar Rheingold is a free project of Kraftreich and is not made, checked or supported by the companies behind these models, and it makes no money with their marks. If a logo is yours and you want it out, open an issue and it will be removed.
