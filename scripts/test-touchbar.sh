#!/bin/sh
# ---metadata---
# @file scripts/test-touchbar.sh
# @description Tests of ./touchbar with a made-up app and a made-up `open` in a temporary folder; never touches the real bar.
# @layer entry
# @depends touchbar
# last-updated: 2026-12-29
# last-model: claude-opus-5-6
# last-change: create (TCH-06)
# ---metadata---
set -u

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
mkdir -p "$tmp/a folder" "$tmp/bin" "$tmp/state"
cp "$root/touchbar" "$tmp/a folder/touchbar"
export RHEINGOLD_TOUCHBAR_DIR="$tmp/state"
printf '#!/bin/sh\necho "open $*"\n' > "$tmp/bin/open"
chmod +x "$tmp/bin/open"
PATH="$tmp/bin:$PATH"
cd /

# expect <name> <exit code> <text that must be in the output> <arguments...>
expect() {
  name=$1 code=$2 text=$3
  shift 3
  out=$("$tmp/a folder/touchbar" "$@" 2>&1)
  got=$?
  case "$out" in *"$text"*) found=yes ;; *) found=no ;; esac
  if [ "$got" -eq "$code" ] && [ "$found" = yes ]; then echo "ok   $name"
  else echo "FAIL $name: exit $got, output: $out"; fail=1; fi
}

for c in start stop demo hooks; do expect "AC2: not built yet ($c)" 1 "Not built yet. Run: ./touchbar build" "$c"; done

app="$tmp/a folder/build/Touchbar Rheingold.app/Contents/MacOS"
mkdir -p "$app"
# Quits like the real one: the pid file goes.
printf '#!/bin/sh\n[ "$1" = --quit ] && rm -f "$RHEINGOLD_TOUCHBAR_DIR/app.pid"\necho "app $*"\n' > "$app/TouchbarRheingold"
chmod +x "$app/TouchbarRheingold"

expect "AC1: no word lists the commands" 0 "./touchbar build"
expect "AC1: commands and the unknown one" 2 "./touchbar hooks" fly
expect "AC1: hooks passes the program on" 0 "app hooks codex" hooks codex
expect "AC1: start opens the app" 0 "open -g $tmp/a folder/build/Touchbar Rheingold.app" start
expect "AC1: stop without a running bar" 0 "not running" stop
expect "AC1: demo with its default pace" 0 "app --demo 4" demo
expect "AC1: demo with a pace" 0 "app --demo 2" demo 2

# A process with the name of the app stands for the running bar (a link: macOS kills a copied system program).
ln -s /bin/sleep "$tmp/bin/TouchbarRheingold"
"$tmp/bin/TouchbarRheingold" 30 &
bar=$!
echo "$bar" > "$tmp/state/app.pid"
expect "AC1: start with a running bar" 0 "running already" start
expect "AC1: demo starts a running bar again" 0 "open -g" demo 1
echo "$bar" > "$tmp/state/app.pid"
expect "AC1: stop quits it" 0 "The bar is off." stop
echo $$ > "$tmp/state/app.pid"
expect "AC1: a pid of another program is no bar" 0 "not running" stop
kill "$bar"
wait "$bar" 2>/dev/null

[ "$fail" -eq 0 ] && echo "test-touchbar: ok"
exit "$fail"
