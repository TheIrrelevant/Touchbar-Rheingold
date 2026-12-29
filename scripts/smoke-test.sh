#!/bin/sh
# ---metadata---
# @file scripts/smoke-test.sh
# @description Starts the whole app three times without the Touch Bar on a temporary folder: no hook yet, a session recorded by the hook command, the session ended. A running bar is not touched.
# @layer entry
# @depends Sources/TouchbarRheingold/Smoke.swift, Sources/TouchbarRheingold/HookCommand.swift
# last-updated: 2026-12-29
# last-model: claude-opus-5-6
# last-change: create (TCH-07)
# ---metadata---
set -eu

cd "$(dirname "$0")/.."
swift build --product TouchbarRheingold >/dev/null 2>&1 || { echo "smoke-test: the build failed, run: swift build"; exit 1; }
# The bare binary, not the app bundle: its hook starts no app.
bin=$(swift build --show-bin-path)/TouchbarRheingold
RHEINGOLD_TOUCHBAR_DIR=$(mktemp -d)
export RHEINGOLD_TOUCHBAR_DIR
trap 'rm -rf "$RHEINGOLD_TOUCHBAR_DIR"' EXIT
fail=0

# expect <name> <line the app must print>
expect() {
  got=$("$bin" --smoke 2>/dev/null)
  if [ "$got" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: $got"; fail=1; fi
}
event() { printf '{"hook_event_name":"%s","session_id":"s1","cwd":"/work/web-shop"}' "$1" | "$bin" hook claude; }

expect "AC3: no hook yet" "not connected: none"
event UserPromptSubmit
expect "AC3: hook to bar" "connected: claude.s1"
event SessionEnd
expect "AC3: session ended" "connected: none"
[ ! -f "$RHEINGOLD_TOUCHBAR_DIR/app.pid" ] || { echo "FAIL AC3: the pid file stayed"; fail=1; }

[ "$fail" -eq 0 ] && echo "smoke-test: ok"
exit "$fail"
