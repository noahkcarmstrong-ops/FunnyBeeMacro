#!/bin/bash
# Sends a new version to everyone. Usage: bash publish.sh "short note about what changed"
# Raise VERSION and change NEWS (the popup people see after the update) in FunnyBeeMacro.ahk first. Every copy of the macro updates itself within a minute or two.
set -e
cd "$(dirname "$0")"
[ "$(git branch --show-current)" = main ] || { echo "Switch to main first"; exit 1; }
git fetch -q origin main
[ -z "$(git log HEAD..origin/main --oneline)" ] || { echo "Someone published in between. Run: git pull --rebase origin main"; exit 1; }
new=$(sed -n 's/^global VERSION := "\([0-9.]*\)".*/\1/p' FunnyBeeMacro.ahk)
old=$(git show origin/main:latest.txt | sed -n '1s/version //p' | tr -d '\r')
[ -n "$new" ] || { echo "Can't find VERSION"; exit 1; }
[ "$new" != "$old" ] && [ "$(printf '%s\n%s\n' "$old" "$new" | sort -V | tail -1)" = "$new" ] || { echo "VERSION is $new, but $old is already out. Raise it first"; exit 1; }
# the zone test has to pass with exactly this code. No exceptions: this goes to every player's PC by itself
code=$( (python3 test/zones.py --hash || python test/zones.py --hash) 2>/dev/null | tr -d '\r')
[ -n "$code" ] && [ "$(head -1 test/passed.txt 2>/dev/null)" = "$code" ] || { echo "Not published: this code hasn't passed the zone test. Run: python3 test/zones.py"; exit 1; }
git add -A
# hash what git stores, so Windows line endings can't break the update
{ echo "version $new"; git ls-files FunnyBeeMacro.ahk LICENSE.md lib | while read -r f; do echo "$(git show ":$f" | sha256sum | cut -d' ' -f1) $f"; done; } > latest.txt
git add latest.txt
git commit -q -m "Version $new${1:+: $1}"
git push origin main
echo "Version $new is out"
