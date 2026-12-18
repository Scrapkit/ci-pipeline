#!/usr/bin/env bash
# The version step of setup-php-project: runs resolve-php.sh in the consumer
# project and writes its result to $GITHUB_OUTPUT as `version`. Run from the
# project directory, with FALLBACK set (empty for the script's own).
#
# A failing script fails the step, writing nothing, so setup-php never gets
# an empty version. The script's stderr (errors, the floor warning) is replayed
# on stdout, where the runner turns ::warning:: lines into annotations (see
# lib/capture.sh).
set -euo pipefail
source "$(dirname "$0")/../lib/capture.sh"

capture version "$(dirname "$0")/resolve-php.sh"
echo "version=$version" >> "$GITHUB_OUTPUT"
