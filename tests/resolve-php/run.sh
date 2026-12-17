#!/usr/bin/env bash
# Runs the resolve-php script against every case in this directory. A case is a
# folder with an optional composer.json and `expected`: the version printed, or
# `error` when the script must fail. A `warns` file means raising to the floor
# must print a warning annotation. A `fallback` file is the fallback PHP version
# the workflow passes; without one, the script uses its own.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
script="$here/../../.github/actions/setup-php-project/resolve-php.sh"
err=$(mktemp)
fail=0
for case in "$here"/*/; do
  name=$(basename "$case")
  want=$(cat "$case/expected")
  fallback=$([ -f "$case/fallback" ] && cat "$case/fallback" || true)
  if got=$(cd "$case" && FALLBACK="$fallback" bash "$script" 2>"$err"); then :; else got=error; fi
  problem=""
  [ "$got" = "$want" ] || problem="got $got, want $want"
  if [ -f "$case/warns" ] && ! grep -q '^::warning' "$err"; then
    problem="${problem:+$problem; }no floor warning"
  elif [ ! -f "$case/warns" ] && grep -q '^::warning' "$err"; then
    problem="${problem:+$problem; }unexpected warning"
  fi
  if [ -z "$problem" ]; then echo "ok   $name -> $got"; else echo "FAIL $name: $problem"; fail=1; fi
done
rm -f "$err"
exit "$fail"
