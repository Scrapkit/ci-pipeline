#!/usr/bin/env bash
# The version step of setup-php-project: runs resolve-php.sh in the consumer
# project and writes its result to $GITHUB_OUTPUT as `version`. Run from the
# project directory, with FALLBACK set (empty for the script's own).
#
# The version is assigned before it is written, so a failing script fails the
# step: inside echo's argument its exit status would be lost and setup-php
# would get an empty version. The script's stderr (errors, the floor warning)
# is replayed on stdout, where the runner turns ::warning:: lines into
# annotations.
set -euo pipefail

messages=$(mktemp)
trap 'rm -f "$messages"' EXIT
version=$(bash "$(dirname "$0")/resolve-php.sh" 2>"$messages") || { cat "$messages"; exit 1; }
cat "$messages"
echo "version=$version" >> "$GITHUB_OUTPUT"
