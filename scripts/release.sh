#!/bin/sh
# ---metadata---
# @file scripts/release.sh
# @description Makes the download of a release: one app for Apple silicon and Intel, zipped, with its SHA-256. Writes only to build/release, does not touch a running bar, publishes nothing.
# @layer entry
# @depends scripts/assemble.sh, Resources/Info.plist (version)
# last-updated: 2026-12-29
# last-model: claude-opus-5-6
# last-change: create
# ---metadata---
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
out="$root/build/release"
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
mkdir -p "$out"

# Command Line Tools cannot build both processors in one go, so each gets its own folder.
build() {
  swift build -c release --product TouchbarRheingold --triple "$1-apple-macosx14.0" --scratch-path "$root/.build/release-$1" >"$out/$1.log" 2>&1
}
build arm64 & arm=$!
build x86_64 & intel=$!
wait "$arm" || { echo "release: arm64 failed, see $out/arm64.log"; exit 1; }
wait "$intel" || { echo "release: x86_64 failed, see $out/x86_64.log"; exit 1; }

path() { swift build -c release --triple "$1-apple-macosx14.0" --scratch-path "$root/.build/release-$1" --show-bin-path; }
lipo -create "$(path arm64)/TouchbarRheingold" "$(path x86_64)/TouchbarRheingold" -output "$out/TouchbarRheingold"
"$root/scripts/assemble.sh" "$out/TouchbarRheingold" "$out/Touchbar Rheingold.app"

zip="Touchbar-Rheingold-$version.zip"
rm -f "$out/$zip"
ditto -c -k --norsrc --keepParent "$out/Touchbar Rheingold.app" "$out/$zip"
(cd "$out" && shasum -a 256 "$zip" | tee "$zip.sha256")
