#!/usr/bin/env bash
# Tests the version step (action.sh) of the setup-php-project action, on top of
# the script cases in resolve-php/: the step must write `version` to
# GITHUB_OUTPUT, replay the floor warning, and fail, writing nothing, when the
# script fails. The step's
# own output is captured, never printed, so its ::warning:: lines don't turn
# into annotations on this repository's runs.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
step="$here/../.github/actions/setup-php-project/action.sh"
fail=0

# run_step <case>: sets $status, $output (GITHUB_OUTPUT content) and $log.
run_step() {
  local out_file log_file
  out_file=$(mktemp); log_file=$(mktemp)
  (cd "$here/resolve-php/$1" && FALLBACK=8.4 GITHUB_OUTPUT="$out_file" bash "$step" >"$log_file" 2>&1)
  status=$?
  output=$(cat "$out_file"); log=$(cat "$log_file")
  rm -f "$out_file" "$log_file"
}

check() { # check <description> <condition-exit-status>
  if [ "$2" -eq 0 ]; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi
}

run_step caret-below-floor
check "writes the resolved version" "$([ "$status" -eq 0 ] && [ "$output" = "version=8.3" ]; echo $?)"
check "replays the floor warning on stdout" "$(grep -q '^::warning' <<<"$log"; echo $?)"

run_step invalid-composer-json
check "fails when the script fails" "$([ "$status" -ne 0 ]; echo $?)"
check "writes no version when it fails" "$([ -z "$output" ]; echo $?)"

exit "$fail"
