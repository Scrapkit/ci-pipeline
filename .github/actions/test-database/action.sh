#!/usr/bin/env bash
# The step of test-database: runs test-database.sh and writes its lines to
# $GITHUB_OUTPUT. Run with DATABASE and VERSION set.
#
# A failing script writes nothing; its stderr (the ::error:: line) is replayed
# on stdout, where the runner turns it into an annotation (see lib/capture.sh).
set -euo pipefail
source "$(dirname "$0")/../lib/capture.sh"

: "${DATABASE?DATABASE must be set}"
: "${VERSION?VERSION must be set}"
capture lines "$(dirname "$0")/test-database.sh" "$DATABASE" "$VERSION"
printf '%s\n' "$lines" >> "$GITHUB_OUTPUT"
echo "Test database:"
printf '%s\n' "$lines"
