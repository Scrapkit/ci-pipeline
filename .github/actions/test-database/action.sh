#!/usr/bin/env bash
# The step of test-database: runs test-database.sh and writes its lines to
# $GITHUB_OUTPUT. Run with DATABASE and VERSION set.
#
# The lines are captured before any is written, so a failing script writes
# nothing; its stderr (the ::error:: line) is replayed on stdout, where the
# runner turns it into an annotation.
set -euo pipefail

: "${DATABASE?DATABASE must be set}"
: "${VERSION?VERSION must be set}"
messages=$(mktemp)
trap 'rm -f "$messages"' EXIT
lines=$(bash "$(dirname "$0")/test-database.sh" "$DATABASE" "$VERSION" 2>"$messages") || { cat "$messages"; exit 1; }
printf '%s\n' "$lines" >> "$GITHUB_OUTPUT"
echo "Test database:"
printf '%s\n' "$lines"
