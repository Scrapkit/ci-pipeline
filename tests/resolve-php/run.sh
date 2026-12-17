#!/usr/bin/env bash
# Runs the resolve-php script against every case in this directory. A case is a
# folder with an optional composer.json and `expected`: the version printed, or
# `error` when the script must fail. A `warns` file means raising to the floor
# must print a warning annotation. Cases use 8.4 as the fallback PHP version.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
script="$here/../../.github/actions/setup-php-project/resolve-php.sh"
err=$(mktemp)
fail=0
for case in "$here"/*/; do
  name=$(basename "$case")
  want=$(cat "$case/expected")
  if got=$(cd "$case" && FALLBACK=8.4 bash "$script" 2>"$err"); then :; else got=error; fi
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
