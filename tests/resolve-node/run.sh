#!/usr/bin/env bash
# Runs the resolve-node script against every case in this directory. A case is
# a folder with the project's version files, if any, and `expected`: what the
# script prints (`file <name>` or `version <v>`), or `error` when it must fail,
# printing an error annotation. Cases use 26 as the fallback Node version.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
script="$here/../../.github/actions/resolve-node/resolve-node.sh"
err=$(mktemp)
fail=0
for case in "$here"/*/; do
  name=$(basename "$case")
  want=$(cat "$case/expected")
  if got=$(cd "$case" && FALLBACK=26 bash "$script" 2>"$err"); then :; else got=error; fi
  problem=""
  [ "$got" = "$want" ] || problem="got $got, want $want"
  if [ "$want" = error ] && ! grep -q '^::error' "$err"; then
    problem="${problem:+$problem; }no error annotation"
  fi
  if [ -z "$problem" ]; then echo "ok   $name -> $got"; else echo "FAIL $name: $problem"; fail=1; fi
done
rm -f "$err"
exit "$fail"
