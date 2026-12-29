#!/bin/sh
# ---metadata---
# @file scripts/check.sh
# @description Architecture and hygiene gate: 200-line limit, metadata header in the first 20 lines, per-target import allowlist, private API only in PrivateTouchBar.swift, no home paths, e-mail addresses or workspace paths.
# @layer entry
# @depends ARCHITECTURE.md section 14
# last-updated: 2026-12-29
# last-model: claude-opus-5-6
# last-change: private paths instead of the fixture comparison (TCH-07)
# ---metadata---
set -u

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
fail=0
err() { echo "check: $*"; fail=1; }

files=$(find Sources Tests scripts -type f \( -name '*.swift' -o -name '*.sh' \))
for f in $files Package.swift touchbar; do
  n=$(wc -l < "$f" | tr -d ' ')
  [ "$n" -gt 200 ] && err "$f has $n lines (max 200)"
  head -20 "$f" | grep -q -- '---metadata---' || err "$f has no metadata header in the first 20 lines"
done

# Import allowlist per layer target (on macOS any target could import AppKit).
allowed() {
  case "$1" in
    TouchbarCore) echo "Foundation" ;;
    TouchbarData) echo "Foundation SQLite3 TouchbarCore" ;;
    TouchbarUI) echo "AppKit QuartzCore Foundation TouchbarCore" ;;
    TouchbarPlatform) echo "AppKit Foundation ObjectiveC ServiceManagement" ;;
    *) echo "*" ;;
  esac
}
for dir in Sources/*/; do
  target=$(basename "$dir")
  ok=$(allowed "$target")
  [ "$ok" = "*" ] && continue
  grep -rhoE '^import [A-Za-z0-9]+' "$dir" | sort -u | while read -r _ mod; do
    case " $ok " in *" $mod "*) ;; *) echo "check: $target imports $mod (not allowed)"; echo x > "$root/.check-fail" ;; esac
  done
done
[ -f .check-fail ] && { fail=1; rm -f .check-fail; }

# Private API lives in one adapter only.
hits=$(grep -rlE 'dlopen|dlsym|NSSelectorFromString|DFR[A-Z]' Sources | grep -v 'TouchbarPlatform/PrivateTouchBar.swift' || true)
[ -n "$hits" ] && err "private API outside PrivateTouchBar.swift: $hits"

# Nothing private in a file that ships: home folders of real people, e-mail addresses, paths of the workspace it grew in.
private=$(git ls-files -z | xargs -0 grep -InE '/Users/[A-Za-z]|[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[a-z]{2,}|\.agents/|VAULT/|GITHUB/' \
  | grep -vE '/Users/(you|u)(/|\*|")|^scripts/check\.sh:' || true)
[ -n "$private" ] && err "private path or address:
$private"

[ "$fail" -eq 0 ] && echo "check: ok"
exit "$fail"
