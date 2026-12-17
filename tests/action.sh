#!/usr/bin/env bash
# Tests the steps (action.sh) of the setup-php-project, setup-node-project,
# changelog-notes and test-database actions, on top of the script cases in
# resolve-php/, resolve-node/, changelog-notes/ and test-database/:
#   - setup-php-project must write `version` to GITHUB_OUTPUT, replay the floor
#     warning, fall back to the script's own version when FALLBACK is empty,
#     and fail, writing nothing, when the script fails;
#   - setup-node-project must write `file` as a path from the workspace root
#     or `version` (the script's own fallback when FALLBACK is empty), and
#     fail, writing nothing, replaying the error, when the script fails;
#   - changelog-notes must write the notes to a file outside the workspace and
#     its path as `notes-file`, and fail, writing nothing, replaying the error,
#     when the script fails;
#   - test-database must write the script's lines as outputs, and fail,
#     writing nothing, replaying the error, when the script fails.
# The steps' own output is captured, never printed, so their ::warning:: and
# ::error:: lines don't turn into annotations on this repository's runs.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
actions="$here/../.github/actions"
fail=0

# run_step <action> <case dir> <env...>: sets $status, $output (GITHUB_OUTPUT
# content) and $log.
run_step() {
  local step="$actions/$1/action.sh" dir="$2" out_file log_file
  shift 2
  out_file=$(mktemp); log_file=$(mktemp)
  (cd "$dir" && env "$@" GITHUB_OUTPUT="$out_file" bash "$step" >"$log_file" 2>&1)
  status=$?
  output=$(cat "$out_file"); log=$(cat "$log_file")
  rm -f "$out_file" "$log_file"
}

check() { # check <description> <condition-exit-status>
  if [ "$2" -eq 0 ]; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi
}

# setup-php-project
run_step setup-php-project "$here/resolve-php/caret-below-floor" FALLBACK=8.4
check "php: writes the resolved version" "$([ "$status" -eq 0 ] && [ "$output" = "version=8.3" ]; echo $?)"
check "php: replays the floor warning on stdout" "$(grep -q '^::warning' <<<"$log"; echo $?)"

run_step setup-php-project "$here/resolve-php/no-composer-json" FALLBACK=
check "php: an empty fallback gives the script's own" "$([ "$status" -eq 0 ] && [ "$output" = "version=8.4" ]; echo $?)"

run_step setup-php-project "$here/resolve-php/invalid-composer-json" FALLBACK=8.4
check "php: fails when the script fails" "$([ "$status" -ne 0 ]; echo $?)"
check "php: writes no version when it fails" "$([ -z "$output" ]; echo $?)"

# setup-node-project
run_step setup-node-project "$here/resolve-node/nvmrc" FALLBACK=26 WD=tests/resolve-node/nvmrc
check "node: writes the declaring file from the workspace root" "$([ "$status" -eq 0 ] && [ "$output" = "file=tests/resolve-node/nvmrc/.nvmrc" ]; echo $?)"

run_step setup-node-project "$here/resolve-node/engines-node" FALLBACK=26 WD=sub/dir/
check "node: drops a trailing slash from the directory" "$([ "$status" -eq 0 ] && [ "$output" = "file=sub/dir/package.json" ]; echo $?)"

run_step setup-node-project "$here/resolve-node/no-package-json" FALLBACK= WD=.
check "node: writes the script's own fallback when none is declared and the input is empty" "$([ "$status" -eq 0 ] && [ "$output" = "version=26" ]; echo $?)"

run_step setup-node-project "$here/resolve-node/invalid-package-json" FALLBACK=26 WD=.
check "node: fails when the script fails" "$([ "$status" -ne 0 ]; echo $?)"
check "node: writes nothing when it fails" "$([ -z "$output" ]; echo $?)"
check "node: replays the error on stdout" "$(grep -q '^::error' <<<"$log"; echo $?)"

# changelog-notes
temp=$(mktemp -d)
case_dir="$here/changelog-notes/bracket-heading"
run_step changelog-notes "$case_dir" TAG=v1.2.3 CHANGELOG=CHANGELOG.md RUNNER_TEMP="$temp"
check "notes: writes the notes file path" "$([ "$status" -eq 0 ] && [ "$output" = "notes-file=$temp/release-notes.md" ]; echo $?)"
check "notes: the file holds the section's notes" "$(cmp -s "$temp/release-notes.md" "$case_dir/expected"; echo $?)"
rm -f "$temp/release-notes.md"

run_step changelog-notes "$here/changelog-notes/missing-section" TAG=v1.2.4 CHANGELOG=CHANGELOG.md RUNNER_TEMP="$temp"
check "notes: fails when the script fails" "$([ "$status" -ne 0 ]; echo $?)"
check "notes: writes nothing when it fails" "$([ -z "$output" ] && [ ! -e "$temp/release-notes.md" ]; echo $?)"
check "notes: replays the error on stdout" "$(grep -q '^::error' <<<"$log"; echo $?)"
rm -rf "$temp"

# test-database
run_step test-database "$here" DATABASE=postgres VERSION=17
check "database: writes the script's lines as outputs" "$([ "$status" -eq 0 ] && [ "$output" = "$(bash "$actions/test-database/test-database.sh" postgres 17)" ]; echo $?)"
check "database: writes the service image" "$(grep -qx 'image=postgres:17' <<<"$output"; echo $?)"

run_step test-database "$here" DATABASE=none VERSION=
check "database: writes an empty service with none" "$([ "$status" -eq 0 ] && grep -qx 'image=' <<<"$output" && grep -qx 'connection={}' <<<"$output"; echo $?)"

run_step test-database "$here" DATABASE=sqlite VERSION=
check "database: fails when the script fails" "$([ "$status" -ne 0 ]; echo $?)"
check "database: writes nothing when it fails" "$([ -z "$output" ]; echo $?)"
check "database: replays the error on stdout" "$(grep -q '^::error' <<<"$log"; echo $?)"

exit "$fail"
