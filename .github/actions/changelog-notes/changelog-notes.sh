#!/usr/bin/env bash
# Prints the release notes for a tag: the body of its section in the changelog.
#
#   changelog-notes.sh <tag> <changelog>
#
# A section starts at a level-2 heading whose first word is the tag's version,
# with or without brackets and a leading v (`## [1.2.3] - 2026-07-25`,
# `## v1.2.3`), and ends at the next level-2 heading. The version is compared
# as a string, so `+` and `.` in it match only themselves.
#
#   - Lines inside fenced code blocks are never headings.
#   - Line endings are normalised: a CRLF changelog works and prints LF.
#   - Blank lines around the body are dropped, and so are the link reference
#     definitions for versions that close a Keep a Changelog file
#     (`[1.2.3]: https://...`, `[Unreleased]: ...`); those for links the notes
#     use stay.
#
# Fails with an ::error:: on stderr, printing nothing, when the changelog is
# missing, has no section for the tag, or the section is empty: a release is
# never published without notes.
set -euo pipefail

tag=${1:?usage: changelog-notes.sh <tag> <changelog>}
changelog=${2:?usage: changelog-notes.sh <tag> <changelog>}

if [ ! -f "$changelog" ]; then
  echo "::error::$changelog does not exist" >&2
  exit 1
fi

notes=$(awk -v want="${tag#v}" '
  { sub(/\r$/, "") }

  # Fences: up to three spaces, then ``` or ~~~; closed by the same character.
  {
    match($0, /^ */)
    marker = substr($0, RLENGTH + 1, 3)
    if (RLENGTH <= 3 && (marker == "```" || marker == "~~~")) {
      if (fence == "") { fence = substr(marker, 1, 1) }
      else if (substr(marker, 1, 1) == fence) { fence = ""; if (found) lines[++n] = $0; next }
    }
  }

  fence == "" && /^## / {
    if (found) { done = 1; exit }
    split(substr($0, 4), words, /[ \t]+/)
    version = words[1]
    if (substr(version, 1, 1) == "[" && substr(version, length(version)) == "]")
      version = substr(version, 2, length(version) - 2)
    sub(/^v/, "", version)
    if (version == want) found = 1
    next
  }

  found { lines[++n] = $0 }

  # A link reference definition for a version or Unreleased: the footer of a
  # Keep a Changelog file, which links each heading to its diff.
  function footer(line) {
    return tolower(line) ~ /^ ? ? ?\[(unreleased|v?[0-9][^]]*)\]:/
  }

  END {
    if (!found) exit 2
    first = 1
    while (first <= n && lines[first] ~ /^[ \t]*$/) first++
    last = n
    while (last >= first && (lines[last] ~ /^[ \t]*$/ || footer(lines[last]))) last--
    for (i = first; i <= last; i++) print lines[i]
  }
' "$changelog") || {
  echo "::error::$changelog has no section for $tag; no release without notes" >&2
  exit 1
}

if [ -z "$notes" ]; then
  echo "::error::The $tag section of $changelog is empty; no release without notes" >&2
  exit 1
fi

printf '%s\n' "$notes"
