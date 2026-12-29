#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

fail() {
  echo "$1" >&2
  exit 1
}

next="${1:-}"
current="$(cat VERSION)"

[[ "$next" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || fail "Usage: scripts/release.sh 1.2.3 (now $current)"
[ "$next" != "$current" ] || fail "$next is already the version"
[ "$(printf '%s\n%s\n' "$current" "$next" | sort -V | tail -n 1)" = "$next" ] || fail "$next is older than $current"
[ "$(git branch --show-current)" = main ] || fail 'Switch to main first'
[ -z "$(git status --porcelain)" ] || fail 'Commit your changes first'
! git rev-parse -q --verify "refs/tags/v$next" >/dev/null || fail "v$next exists already"
awk '/^## Unreleased$/ { on = 1; next } /^## / { on = 0 } on && /^- / { found = 1 } END { exit !found }' CHANGELOG.md ||
  fail 'Write what changed under "Unreleased" in CHANGELOG.md first'

undo() {
  git checkout -q -- VERSION CHANGELOG.md
}
trap undo ERR

echo "$next" >VERSION
awk -v title="## $next - $(date +%F)" '{ print } /^## Unreleased$/ { print ""; print title }' CHANGELOG.md >CHANGELOG.new
cat CHANGELOG.new >CHANGELOG.md
rm CHANGELOG.new
scripts/check.sh

git commit -q -m "build(setup): release $next" VERSION CHANGELOG.md
trap - ERR
git tag -a "v$next" -m "Darkmatter $next"
printf '%s\n' "Darkmatter $next is ready. Publish it with:" "  git push origin main v$next"
