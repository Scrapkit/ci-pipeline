#!/usr/bin/env bash
# Runs the resolve-node script against every case in this directory. A case is
# a folder with the project's version files, if any, and `expected`: what the
# script prints (`file <name>` or `version <v>`), or `error` when it must fail,
# printing an error annotation. A `fallback` file is the fallback Node version
# the workflow passes; without one, the script uses its own.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
script="$here/../../.github/actions/setup-node-project/resolve-node.sh"
err=$(mktemp)
fail=0
for case in "$here"/*/; do
  name=$(basename "$case")
  want=$(cat "$case/expected")
  fallback=$([ -f "$case/fallback" ] && cat "$case/fallback" || true)
  if got=$(cd "$case" && FALLBACK="$fallback" bash "$script" 2>"$err"); then :; else got=error; fi
  problem=""
  [ "$got" = "$want" ] || problem="got $got, want $want"
  if [ "$want" = error ] && ! grep -q '^::error' "$err"; then
    problem="${problem:+$problem; }no error annotation"
  fi
  if [ -z "$problem" ]; then echo "ok   $name -> $got"; else echo "FAIL $name: $problem"; fail=1; fi
done
rm -f "$err"
exit "$fail"
