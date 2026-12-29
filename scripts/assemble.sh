#!/bin/sh
# ---metadata---
# @file scripts/assemble.sh
# @description Puts a built binary and the resources into an app bundle and signs it ad hoc: assemble.sh <binary> <app path>. An app at that path is replaced.
# @layer entry
# @depends Resources/, adr/0004-build-tool-swiftpm.md
# last-updated: 2026-12-29
# last-model: claude-opus-5-6
# last-change: taken out of bundle.sh, release.sh needs it too
# ---metadata---
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
bin=$1
app=$2
case "$app" in *.app) ;; *) echo "assemble: $app is no app path"; exit 2 ;; esac

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/TouchbarRheingold"
cp "$root/Resources/Info.plist" "$app/Contents/Info.plist"
[ -f "$root/Resources/r-glyph.json" ] && cp "$root/Resources/r-glyph.json" "$app/Contents/Resources/"
cp "$root/Resources/settings.default.ini" "$root/LICENSE" "$root/THIRD-PARTY-NOTICES.md" "$app/Contents/Resources/"
cp -R "$root/Resources/icons" "$app/Contents/Resources/icons"

# Desktop files can carry Finder / iCloud extended attributes that codesign refuses.
# iCloud may write them again between the two steps, so try a few times.
n=0
until xattr -cr "$app" && codesign --force --sign - "$app"; do
  n=$((n + 1))
  [ "$n" -ge 5 ] && { echo "assemble: signing failed"; exit 1; }
  sleep 1
done
