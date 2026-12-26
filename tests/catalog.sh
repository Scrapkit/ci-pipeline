#!/usr/bin/env bash
# examples/catalog.json is read by a tool (the add-ci-workflows skill of
# Scrapkit/engineering-kit), so it must agree with the workflows and the
# examples: every public reusable workflow has one entry, every example is in
# it, each example calls its entry's workflow at the current major, runs when
# its own file changes, and passes no input of its own; every input an entry
# lists exists in the workflow; only known condition keys are used.
set -uo pipefail
cd "$(dirname "$0")/.."
catalog=examples/catalog.json
fail=0
problem() { echo "FAIL $1"; fail=1; }

jq -e '.workflows | length > 0' "$catalog" >/dev/null || { echo "FAIL $catalog is not a catalog"; exit 1; }
major=$(sed -nE 's/^## \[([0-9]+)\..*/\1/p' CHANGELOG.md | head -n1)

public=$(cd .github/workflows && grep -l '^  workflow_call:' *.yml | grep -v '^_' | sort)
listed=$(jq -r '.workflows[].workflow' "$catalog" | sort)
[ "$public" = "$listed" ] || problem "catalog and public workflows differ: $(diff <(echo "$public") <(echo "$listed") | grep '^[<>]' | tr '\n' ' ')"
examples=$(ls examples/*.yml | sort)
listed=$(jq -r '.workflows[].example' "$catalog" | sort)
[ "$examples" = "$listed" ] || problem "catalog and examples differ: $(diff <(echo "$examples") <(echo "$listed") | grep '^[<>]' | tr '\n' ' ')"

unknown=$(jq -r '[.workflows[].when | keys[]] | unique - ["composerAll","composerAny","files","filesNone","npmAny","npmScripts","versionTags"] | join(", ")' "$catalog")
[ -z "$unknown" ] || problem "unknown condition keys: $unknown"

while IFS=$'\t' read -r workflow example target; do
  [ -f "$example" ] && [ -f ".github/workflows/$workflow" ] || continue
  grep -qxF "    uses: Scrapkit/ci-pipeline/.github/workflows/$workflow@v$major" "$example" || problem "$example does not call $workflow@v$major"
  [ "$(grep -c '^    uses:' "$example")" -eq 1 ] || problem "$example does not call exactly one workflow"
  ! grep -q '^    with:' "$example" || problem "$example passes inputs, which belong to the project"
  grep -qF "# Copied as is from $example in" "$example" || problem "$example does not say where it comes from"
  if grep -q 'paths:' "$example"; then
    grep -qxF "      - \".github/workflows/$target\"" "$example" || problem "$example does not run when $target changes"
  fi
  inputs=$(sed -n '/^    inputs:$/,/^[a-z]*:$/p' ".github/workflows/$workflow" | sed -n 's/^      \([a-z][a-z-]*\):$/\1/p')
  for input in $(jq -r --arg w "$workflow" '.workflows[] | select(.workflow == $w) | .inputs[]' "$catalog"); do
    grep -qx "$input" <<<"$inputs" || problem "$workflow has no input $input"
  done
  grep -qF "copy [\`$example\`]($example) to" README.md && grep -qF "\`.github/workflows/$target\`." README.md || problem "README.md does not say to copy $example to $target"
done < <(jq -r '.workflows[] | [.workflow, .example, .target] | @tsv' "$catalog")

[ "$fail" -eq 0 ] && echo "ok   catalog, examples and workflows agree ($(jq '.workflows | length' "$catalog"))"
exit "$fail"
