#!/bin/sh
# ---metadata---
# @file scripts/bundle.sh
# @description Builds the release binary with SwiftPM and makes build/Touchbar Rheingold.app from it; links the settings of the user into this folder.
# @layer entry
# @depends Package.swift, scripts/assemble.sh, adr/0004-build-tool-swiftpm.md
# last-updated: 2026-12-29
# last-model: claude-opus-5-6
# last-change: the bundle itself is made by assemble.sh
# ---metadata---
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"

swift build -c release --product TouchbarRheingold
bin=$(swift build -c release --show-bin-path)/TouchbarRheingold

app="$root/build/Touchbar Rheingold.app"
# A running copy quits itself before its bundle is replaced (ADR 0007, no kill). Only copies that
# write the pid file understand --quit; an older binary would start a full app instead.
pidfile="${RHEINGOLD_TOUCHBAR_DIR:-$HOME/.rheingold/touchbar}/app.pid"
if [ -f "$pidfile" ] && [ -x "$app/Contents/MacOS/TouchbarRheingold" ]; then
  "$app/Contents/MacOS/TouchbarRheingold" --quit || true
  sleep 1
fi
"$root/scripts/assemble.sh" "$bin" "$app"

# The settings of the user live beside the state records (ADR 0011); links show them in this folder.
base="${RHEINGOLD_TOUCHBAR_DIR:-$HOME/.rheingold/touchbar}"
for name in settings.ini icons; do
  if [ -L "$name" ] || [ ! -e "$name" ]; then ln -sfn "$base/$name" "$name"
  else echo "bundle: $name in this folder is no link, the app reads $base/$name"; fi
done
echo "built: $app"
