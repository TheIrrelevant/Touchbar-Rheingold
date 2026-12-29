---
type: adr
description: SwiftPM targets as layers, Swift Testing, and a small script for the app bundle; no Xcode project.
status: approved
date: 2026-12-05
owner: maintainer
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: shortened to what holds for this repo (TCH-07)
depends: [../ARCHITECTURE.md]
---

# 0004. SwiftPM and a bundle script

## Context

The app needs borders between its layers, tests without AppKit and an app bundle. Command Line Tools should be enough to build it.

## Options

1. One `swiftc` call: no borders, no tests.
2. An Xcode project: needs Xcode, and its project file is hard to review.
3. SwiftPM and `scripts/bundle.sh`.

## Decision

Option 3. Five targets and two test targets; the script builds a release, adds `Info.plist` and the resources and signs ad hoc.

## Consequences

- An import against the layer direction does not compile; imports of system frameworks are checked by `scripts/check.sh`.
- With Command Line Tools alone the tests need the plugin path of Swift Testing (`AGENTS.md`).
- A bundle built on one Mac is meant for that Mac: it is not notarised.
