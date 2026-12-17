#!/usr/bin/env bash
# Prints the PHP version a workflow should run on, as major.minor, for the
# consumer project in the current directory.
#
#   1. Declared PHP version: composer.json#config.platform.php if set, else the
#      lowest version of the newest branch require.php allows — upper bounds
#      dropped, so "^8.3 || ^8.5" gives 8.5 and ">= 8.4 < 8.6" gives 8.4.
#   2. None declared: the fallback PHP version, $FALLBACK_PHP below, or
#      $FALLBACK when not empty (the workflow's php-version input).
#   3. Anything below the PHP floor is raised to it.
#
# The floor moves only with a major release of the workflows (see CONTEXT.md);
# the fallback is bumped by hand, with a release.
set -euo pipefail

FLOOR="8.3"
FALLBACK_PHP="8.4"
FALLBACK=${FALLBACK:-$FALLBACK_PHP}

# Every version in the text, as major.minor: "8" -> 8.0, "8.4.10" -> 8.4.
versions() {
  grep -oE '[0-9]+(\.[0-9]+)*' | sed -E 's/^([0-9]+)$/\1.0/; s/^([0-9]+\.[0-9]+).*/\1/'
}

platform=""
constraint=""
if [ -f composer.json ]; then
  platform=$(jq -r '.config.platform.php // empty' composer.json)
  constraint=$(jq -r '.require.php // empty' composer.json)
fi

if [ -n "$platform" ]; then
  version=$(versions <<<"$platform" | head -n1 || true)
else
  version=$(sed -E 's/<=?[[:space:]]*[^ ,|]*//g' <<<"$constraint" | versions | sort -V | tail -n1 || true)
fi
version=${version:-$FALLBACK}

# Raise to the floor: the lower of the two, version-sorted, is not the version.
# The warning (on stderr; the action replays it as an annotation) explains a
# composer install that fails because the project caps PHP below the floor.
if [ "$(printf '%s\n%s\n' "$version" "$FLOOR" | sort -V | head -n1)" != "$FLOOR" ]; then
  echo "::warning title=PHP raised to the floor::This project resolves to PHP $version, below the $FLOOR floor of these workflows: running on $FLOOR. To keep running on $version, stay on Scrapkit/ci-pipeline@v1." >&2
  version=$FLOOR
fi

echo "$version"
