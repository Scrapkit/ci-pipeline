#!/usr/bin/env bash
# The version step of setup-node-project: runs resolve-node.sh in the consumer
# project and writes its result to $GITHUB_OUTPUT, as `file` (a path from the
# workspace root, which is where setup-node's node-version-file starts) or
# `version`.
# Run from the project directory, with WD (that directory, as given to the
# action) and FALLBACK set (empty for the script's own).
#
# The source is assigned before it is written, so a failing script fails the
# step. The script's stderr (the invalid package.json error) is replayed on
# stdout, where the runner turns ::error:: lines into annotations.
set -euo pipefail

: "${WD:?WD must be set}"
messages=$(mktemp)
trap 'rm -f "$messages"' EXIT
source=$(bash "$(dirname "$0")/resolve-node.sh" 2>"$messages") || { cat "$messages"; exit 1; }
cat "$messages"
case "$source" in
  "file "*) echo "file=${WD%/}/${source#file }" >> "$GITHUB_OUTPUT" ;;
  "version "*) echo "version=${source#version }" >> "$GITHUB_OUTPUT" ;;
  *) echo "::error::resolve-node.sh printed \"$source\""; exit 1 ;;
esac
