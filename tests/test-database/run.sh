#!/usr/bin/env bash
# Runs the test-database script against every case in this directory. A case
# is a folder with `database`, `version` when the case sets one, and
# `expected`: the lines the script must print, or `error` when it must fail,
# printing an error annotation that contains the text of `message`.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
script="$here/../../.github/actions/test-database/test-database.sh"
err=$(mktemp)
fail=0
for case in "$here"/*/; do
  name=$(basename "$case")
  want=$(cat "$case/expected")
  version=$([ -f "$case/version" ] && cat "$case/version" || true)
  if got=$(bash "$script" "$(cat "$case/database")" "$version" 2>"$err"); then :; else got=error; fi
  problem=""
  [ "$got" = "$want" ] || problem="got:
$got
want:
$want"
  if [ "$want" = error ]; then
    grep -q '^::error' "$err" || problem="${problem:+$problem; }no error annotation"
    grep -qF -- "$(cat "$case/message")" "$err" || problem="${problem:+$problem; }error does not say \"$(cat "$case/message")\""
  fi
  if [ -z "$problem" ]; then echo "ok   $name"; else echo "FAIL $name: $problem"; fail=1; fi
done
rm -f "$err"
exit "$fail"
