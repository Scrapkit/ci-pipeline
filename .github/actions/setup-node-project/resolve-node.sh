#!/usr/bin/env bash
# Prints where actions/setup-node should take the Node version from, for the
# consumer project in the current directory: `file <name>` or `version <v>`.
#
#   1. Declared Node version: the first of .nvmrc, .node-version, and a
#      package.json that names a Node version in a field setup-node reads
#      (volta.node, devEngines.runtime for node, engines.node, volta.extends).
#   2. None declared: `version` and the fallback Node version, $FALLBACK_NODE
#      below (the current LTS, bumped by hand with a release), or $FALLBACK
#      when not empty (the workflow's node-version input).
#
# The version itself (ranges, aliases such as lts/*) is left to setup-node. A
# package.json that declares no Node version must not be passed to it: finding
# none, setup-node only warns and leaves the runner's preinstalled Node.
set -euo pipefail

FALLBACK_NODE="26"
FALLBACK=${FALLBACK:-$FALLBACK_NODE}

if [ -f .nvmrc ]; then echo "file .nvmrc"; exit 0; fi
if [ -f .node-version ]; then echo "file .node-version"; exit 0; fi

if [ -f package.json ]; then
  # The same fields, in the same truthiness, as setup-node v6's
  # getNodeVersionFromFile; `try` keeps a field of an unexpected type from
  # failing the whole check.
  if ! declares=$(jq -r '
      def set: . != null and . != false and . != "";
      if type != "object" then false else
        (try (.volta.node | set) catch false)
        or (try ([.devEngines.runtime // empty] | flatten
                 | any(.[]; (.name | type) == "string"
                            and (.name | ascii_downcase) == "node"
                            and (.version | set))) catch false)
        or (try (.engines.node | set) catch false)
        or (try (.volta.extends | set) catch false)
      end' package.json 2>/dev/null); then
    echo "::error title=Invalid package.json::package.json is not valid JSON: cannot tell whether it declares a Node version." >&2
    exit 1
  fi
  if [ "$declares" = "true" ]; then echo "file package.json"; exit 0; fi
fi

echo "version $FALLBACK"
