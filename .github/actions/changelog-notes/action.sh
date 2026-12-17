#!/usr/bin/env bash
# The step of changelog-notes: runs changelog-notes.sh in the consumer project,
# writes the notes to a file in $RUNNER_TEMP, outside the workspace, and its
# path to $GITHUB_OUTPUT as `notes-file`. Run from the project directory, with
# TAG and CHANGELOG set.
#
# The script's stderr (its ::error:: line) is replayed on stdout, where the
# runner turns it into an annotation; on failure nothing is written.
set -euo pipefail

: "${TAG:?TAG must be set}"
: "${CHANGELOG:?CHANGELOG must be set}"
: "${RUNNER_TEMP:?RUNNER_TEMP must be set}"
messages=$(mktemp)
trap 'rm -f "$messages"' EXIT
notes=$(bash "$(dirname "$0")/changelog-notes.sh" "$TAG" "$CHANGELOG" 2>"$messages") || { cat "$messages"; exit 1; }

file="$RUNNER_TEMP/release-notes.md"
printf '%s\n' "$notes" > "$file"
echo "notes-file=$file" >> "$GITHUB_OUTPUT"
echo "Notes for $TAG:"
cat "$file"
