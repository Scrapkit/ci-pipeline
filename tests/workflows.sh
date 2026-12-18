#!/usr/bin/env bash
# Every workflow that runs on PHP (it has a php-version input) must set PHP up
# through the shared action, passing that input as the fallback, empty by
# default so the action's own fallback PHP version applies, and never
# install PHP or Composer packages itself. The workflows that boot the Laravel
# app (_pest, behind pest and pest-browser, and vite-build) ask the action for
# the Laravel environment; the others, checks among them, never do. No workflow
# creates the .env itself.
#
# Every workflow that runs on Node (it has a node-version input) must set Node
# up through the shared action, passing that input as the fallback, empty by
# default like php-version, and never set up Node or install npm packages
# itself.
#
# The GitHub Release workflow must take its notes from the shared action and
# never parse the changelog itself, and this repository's release.yml must
# call it locally, so a release runs the code it releases.
#
# Every workflow that runs a test database (it has a database-version input)
# must describe it with the shared action, passing it the database inputs,
# build its one service from that job's outputs, and pass the DB_* variables
# only through the connection output. There is one such workflow, _pest.yml,
# which the self-test runs end to end, so it is not compared with a copy.
#
# A wrapper (any workflow that calls an internal _*.yml) is the public
# interface of that internal workflow: one job that calls it and runs no steps,
# using every input of its own (passed through, or inside the command it
# hands over), passing php-version and node-version as they are, empty by
# default, and setting nothing up itself. The Pest wrappers (pest.yml,
# pest-browser.yml) pass every input through by name and say whether the
# suite is a browser one. The PHP, Node and database checks above apply to the
# internal workflows, not to the wrappers.
#
# The PHP floor is written out only in resolve-php.sh (FLOOR) and the README's
# "PHP version" section: workflows (self-tests aside), examples and the rest of
# the README refer to it as "the PHP floor". Likewise the default database
# tags: only in test-database.sh and the README's "Test database" table, which
# must agree with it.
#
# A Laravel app is one test, `[ -f artisan ]` (CONTEXT.md): laravel-env.sh and
# vite-build.yml make it, nothing else under .github looks for artisan another
# way, and vite-build sets PHP up only when its test found one.
#
# Every action step (.github/actions/*/action.sh) runs its script through the
# shared capture helper (lib/capture.sh) and keeps no copy of it: no temp file
# or trap of its own.
#
# Every workflow that uses the shared actions checks ci-pipeline out at its
# own commit and moves it out of the workspace with the two steps below, word
# for word, and uses the actions from there (docs/adr/0001).
set -uo pipefail
cd "$(dirname "$0")/../.github/workflows"
fail=0

# The ci-pipeline checkout and its move out of the workspace, word for word.
actions=./../../_temp/ci-pipeline/.github/actions
checkout='      - name: Checkout ci-pipeline
        uses: actions/checkout@v5
        with:
          repository: ${{ job.workflow_repository }}
          ref: ${{ job.workflow_sha }}
          path: .ci-pipeline
          sparse-checkout: .github/actions/
          sparse-checkout-cone-mode: false
          persist-credentials: false

      # Out of the workspace, so no tool scans it, and still there when the
      # actions'"'"' post steps run at the end of the job.
      - name: Move ci-pipeline out of the workspace
        run: |
          if [ "$(realpath "$GITHUB_WORKSPACE/../../_temp")" != "$(realpath "$RUNNER_TEMP")" ]; then
            echo "::error::ci-pipeline needs the GitHub-hosted runner layout, RUNNER_TEMP at \$GITHUB_WORKSPACE/../../_temp (docs/adr/0001); here RUNNER_TEMP is $RUNNER_TEMP"
            exit 1
          fi
          rm -rf "$RUNNER_TEMP/ci-pipeline"
          mv .ci-pipeline "$RUNNER_TEMP/ci-pipeline"'

checkout_problems() { # checkout_problems <workflow>: appends to problems
  local checkouts content rest blocks
  checkouts=$(grep -c 'path: .ci-pipeline$' "$1")
  content=$(cat "$1")
  rest=${content//"$checkout"/}
  blocks=$(( (${#content} - ${#rest}) / ${#checkout} ))
  [ "$checkouts" -gt 0 ] || problems+=("does not check out ci-pipeline")
  [ "$blocks" -eq "$checkouts" ] || problems+=("ci-pipeline checkout or move differs from the shared steps")
  grep -q '\.ci-pipeline/\.github' "$1" && problems+=("uses the actions from inside the workspace")
  grep -q 'rm -rf \.ci-pipeline' "$1" && problems+=("removes .ci-pipeline instead of moving it")
}

line_of() { # line_of <workflow> <fixed string>: first line number, or 0
  local n
  n=$(grep -nF -m1 -- "$2" "$1" | cut -d: -f1)
  echo "${n:-0}"
}

report() { # report <workflow>
  if [ ${#problems[@]} -eq 0 ]; then
    echo "ok   $1"
  else
    echo "FAIL $1: $(IFS=';'; echo "${problems[*]}")"
    fail=1
  fi
}

# The wrappers: they set nothing up themselves, the internal workflow does.
internal_call='^    uses: \./\.github/workflows/_[a-z-]+\.yml$'
wrappers=$(grep -lE "$internal_call" *.yml | tr '\n' ' ')
is_wrapper() { [[ " $wrappers " == *" $1 "* ]]; }

checked=0
for wf in $(grep -l '^      php-version:' *.yml); do
  is_wrapper "$wf" && continue
  checked=$((checked + 1))
  problems=()
  grep -qF "uses: $actions/setup-php-project" "$wf" || problems+=("does not use the setup-php-project action")
  grep -q 'shivammathur/setup-php' "$wf" && problems+=("sets up PHP itself")
  grep -q 'composer install' "$wf" && problems+=("installs Composer packages itself")
  grep -qE 'key:generate|\.env\.example' "$wf" && problems+=("creates the Laravel .env itself")
  case "$wf" in
    _pest.yml | vite-build.yml)
      grep -qx '          laravel-env: "true"' "$wf" || problems+=("does not ask for the Laravel environment") ;;
    *)
      grep -q 'laravel-env:' "$wf" && problems+=("asks for the Laravel environment") ;;
  esac
  checkout_problems "$wf"
  grep -A4 '^      php-version:' "$wf" | grep -qx '        default: ""' || problems+=("php-version default is not empty")
  grep -qx '          fallback: ${{ inputs.php-version }}' "$wf" || problems+=("does not pass php-version as the fallback")
  report "php  $wf"
done
# Guards the selection itself: if the input is renamed, nothing is checked.
if [ "$checked" -lt 4 ]; then
  echo "FAIL fewer than four workflows set PHP up (_pest, _php-tool, rector-check, vite-build)"
  fail=1
fi

checked=0
for wf in $(grep -l '^      node-version:' *.yml); do
  is_wrapper "$wf" && continue
  checked=$((checked + 1))
  problems=()
  [ "$(grep -cF "uses: $actions/setup-node-project" "$wf")" -eq 1 ] || problems+=("does not set Node up through the setup-node-project action exactly once")
  grep -qE '\.nvmrc|[^.a-z]\.node-version|"(engines|node)"' "$wf" && problems+=("resolves the Node version itself")
  grep -q 'actions/setup-node@' "$wf" && problems+=("sets up Node itself")
  grep -qE '\bnpm (ci|install|i)\b' "$wf" && problems+=("installs npm packages itself")
  checkout_problems "$wf"
  grep -A4 '^      node-version:' "$wf" | grep -qx '        default: ""' || problems+=("node-version default is not empty")
  grep -qx '          fallback: ${{ inputs.node-version }}' "$wf" || problems+=("does not pass node-version as the fallback")
  report "node $wf"
done
if [ "$checked" -lt 3 ]; then
  echo "FAIL fewer than three workflows set Node up (_node-tool, _pest, vite-build)"
  fail=1
fi

checked=0
for wf in $(grep -lx '      database-version:' *.yml); do
  is_wrapper "$wf" && continue
  checked=$((checked + 1))
  problems=()
  [ "$(grep -cF "uses: $actions/test-database" "$wf")" -eq 1 ] || problems+=("does not describe the database through the test-database action exactly once")
  grep -qx '          database: ${{ inputs.database }}' "$wf" || problems+=("does not pass the database input to the action")
  grep -qx '          version: ${{ inputs.database-version }}' "$wf" || problems+=("does not pass database-version to the action")
  checkout_problems "$wf"
  grep -qx '    needs: database' "$wf" || problems+=("test job does not need the database job")
  for key in image options; do
    grep -qx "        $key: \${{ needs.database.outputs.$key }}" "$wf" || problems+=("service $key does not come from the database job")
  done
  for key in env ports; do
    grep -qx "        $key: \${{ fromJSON(needs.database.outputs.$key) }}" "$wf" || problems+=("service $key does not come from the database job")
  done
  [ "$(grep -c '^    services:' "$wf")" -eq 1 ] || problems+=("does not declare exactly one services block")
  grep -qE 'image: (mariadb|mysql|postgres)|DB_CONNECTION:' "$wf" && problems+=("sets up a database itself")
  grep -q 'env: ${{ fromJSON(needs.database.outputs.connection) }}' "$wf" || problems+=("does not pass the connection to the tests")
  grep -A4 '^      database:' "$wf" | grep -q 'type: string' || problems+=("has no database input")
  report "db   $wf"
done
if [ "$checked" -lt 1 ]; then
  echo "FAIL no workflow runs a test database (_pest)"
  fail=1
fi

for wf in $wrappers; do
  problems=()
  internal=$(grep -E "$internal_call" "$wf" | sed 's|.*/||')
  [ "$(grep -cE "$internal_call" "$wf")" -eq 1 ] || problems+=("does not call exactly one internal workflow")
  [[ "$wf" == _* ]] && problems+=("is internal itself")
  [ -f "$internal" ] || problems+=("calls $internal, which does not exist")
  [ "$(sed -n '/^jobs:$/,$p' "$wf" | grep -cE '^  [a-z][a-z-]*:$')" -eq 1 ] || problems+=("has more than the one job")
  grep -q '^    steps:' "$wf" && problems+=("runs steps itself")
  grep -qE 'setup-php|setup-node|composer install|\bnpm (ci|install|i)\b|\.ci-pipeline' "$wf" && problems+=("sets something up itself")
  for input in $(sed -n '/^    inputs:$/,/^jobs:$/p' "$wf" | sed -n 's/^      \([a-z][a-z-]*\):$/\1/p'); do
    grep -qF "\${{ inputs.$input }}" "$wf" || problems+=("does not use input $input")
  done
  for input in php-version node-version; do
    grep -q "^      $input:\$" "$wf" || continue
    grep -A4 "^      $input:\$" "$wf" | grep -qx '        default: ""' || problems+=("$input default is not empty")
    grep -qxF "      $input: \${{ inputs.$input }}" "$wf" || problems+=("does not pass $input through")
  done
  if [ "$internal" = _pest.yml ]; then
    grep -qxE '      browser: (true|false)' "$wf" || problems+=("does not say whether the suite is a browser one")
    for input in $(sed -n '/^    inputs:$/,/^jobs:$/p' "$wf" | sed -n 's/^      \([a-z][a-z-]*\):$/\1/p'); do
      grep -qxF "      $input: \${{ inputs.$input }}" "$wf" || problems+=("does not pass $input through")
    done
  fi
  report "wrap $wf"
done
# Guards the selection: the six tools and the two Pest suites.
if [ "$(wc -w <<<"$wrappers")" -lt 8 ]; then
  echo "FAIL fewer than eight wrappers call an internal workflow"
  fail=1
fi
# Every internal workflow has a wrapper, and no workflow calls one otherwise.
for wf in _*.yml; do
  grep -qE "^    uses: \./\.github/workflows/$wf\$" $wrappers || { echo "FAIL $wf has no wrapper"; fail=1; }
done
for wf in $(grep -lE 'uses: \./\.github/workflows/_' *.yml); do
  is_wrapper "$wf" || { echo "FAIL $wf calls an internal workflow without being a wrapper"; fail=1; }
done

problems=()
wf=github-release.yml
grep -qF "uses: $actions/changelog-notes" "$wf" || problems+=("does not use the changelog-notes action")
grep -qE '\b(awk|sed)\b' "$wf" && problems+=("parses the changelog itself")
checkout_problems "$wf"
code=$(line_of "$wf" 'name: Checkout code')
ours=$(line_of "$wf" 'path: .ci-pipeline')
[ "$code" -gt 0 ] && [ "$code" -lt "$ours" ] || problems+=("checks out the code after ci-pipeline, which removes it")
report "notes $wf"

# This repository releases itself with the github-release.yml it releases,
# never with one at a tag.
problems=()
wf=release.yml
[ "$(grep -cE 'uses: .*github-release\.yml' "$wf")" -eq "$(grep -cx '    uses: ./.github/workflows/github-release.yml' "$wf")" ] || problems+=("calls github-release.yml other than locally")
grep -qx '    uses: ./.github/workflows/github-release.yml' "$wf" || problems+=("does not call the local github-release.yml")
report "self $wf"

# The PHP floor, written out in one place. Lines are joined and comment
# markers dropped, so a phrase wrapped over two comment lines still matches.
floor=$(sed -n 's/^FLOOR="\(.*\)"$/\1/p' ../actions/setup-php-project/resolve-php.sh)
if [ -z "$floor" ]; then
  echo "FAIL no FLOOR in resolve-php.sh"
  fail=1
else
  floor_re="(below|under) (the )?\**${floor//./\\.}\**|${floor//./\\.} floor"
  floor_text() { tr '\n' ' ' | sed -E 's/[[:space:]]+#?[[:space:]]*/ /g'; }
  # in_section <0|1>: the README's "PHP version" section (1) or the rest (0).
  in_section() { awk -v want="$1" '/^## /{s=($0=="## PHP version")} s==want' ../../README.md; }
  floor_fail=0
  for f in $(ls *.yml | grep -v '^self-test') ../../examples/*.yml; do
    floor_text <"$f" | grep -qE "$floor_re" && { echo "FAIL ${f#../../} writes the PHP floor ($floor) out"; floor_fail=1; }
  done
  in_section 0 | floor_text | grep -qE "$floor_re" && { echo "FAIL README.md writes the PHP floor ($floor) out of its PHP version section"; floor_fail=1; }
  # Guards the pattern: the README's own section must still match it.
  in_section 1 | floor_text | grep -qE "$floor_re" || { echo "FAIL the README's PHP version section does not state the floor ($floor)"; floor_fail=1; }
  if [ "$floor_fail" -eq 0 ]; then
    echo "ok   floor $floor written out only in resolve-php.sh and the README's PHP version section"
  else
    fail=1
  fi
fi

# The default database tags, written out in one place: test-database.sh and the
# README's "Test database" table, which must give the same tags.
defaults=$(awk '/^  [a-z]+\)$/{e=$1; sub(/\)$/, "", e)} /^    default=/{d=$1; sub(/^default=/, "", d); sub(/;$/, "", d); print e, d}' ../actions/test-database/test-database.sh)
if [ "$(wc -l <<<"$defaults")" -ne 3 ]; then
  echo "FAIL expected 3 default tags in test-database.sh, found: ${defaults:-none}"
  fail=1
else
  db_fail=0
  # in_db_section <0|1>: the README's "Test database" section (1) or the rest (0).
  in_db_section() { awk -v want="$1" '/^#+ /{s=($0=="#### Test database")} s==want' ../../README.md; }
  while read -r engine tag; do
    # The engine, up to four non-alphanumerics, then the tag not followed by
    # more of a version ("mariadb 11", "mariadb:11", "mariadb (`11`)", not "11.4").
    re="${engine}[^a-z0-9]{0,4}${tag//./\\.}([^.0-9]|\\.([^0-9]|\$)|\$)"
    for f in $(ls *.yml | grep -v '^self-test') ../../examples/*.yml; do
      floor_text <"$f" | grep -qE "$re" && { echo "FAIL ${f#../../} writes the default $engine tag ($tag) out"; db_fail=1; }
    done
    in_db_section 0 | floor_text | grep -qE "$re" && { echo "FAIL README.md writes the default $engine tag ($tag) out of its Test database section"; db_fail=1; }
    readme_tag=$(in_db_section 1 | sed -nE "s/^\| \`$engine\` +\| \`[a-z]+\` \(\`([^\`]+)\`.*/\1/p")
    [ "$readme_tag" = "$tag" ] || { echo "FAIL the README's Test database table gives $engine \"$readme_tag\", test-database.sh \"$tag\""; db_fail=1; }
  done <<<"$defaults"
  if [ "$db_fail" -eq 0 ]; then
    echo "ok   default database tags ($(paste -sd, <<<"$defaults")) written out only in test-database.sh and the README's Test database table"
  else
    fail=1
  fi
fi

# The Laravel app test, the same in both places that make it.
laravel_problems=()
for f in ../actions/setup-php-project/laravel-env.sh vite-build.yml; do
  grep -qF '[ -f artisan ]' "$f" || laravel_problems+=("${f#../} does not test [ -f artisan ]")
done
others=$(grep -rlE '(-[a-z]|exists|is_file)[ (]*.?artisan' .. | grep -vxE '\.\./actions/setup-php-project/laravel-env\.sh|\./vite-build\.yml|\.\./workflows/vite-build\.yml' || true)
[ -z "$others" ] || laravel_problems+=("artisan tested also in $(echo $others)")
# vite-build: the Detect Laravel step is the test, and the PHP setup waits for it.
awk '/- name: Set up PHP project/{getline; print; exit}' vite-build.yml | grep -qx "        if: steps.laravel.outputs.detected == 'true'" || laravel_problems+=("vite-build.yml sets PHP up without the Laravel app test")
if [ ${#laravel_problems[@]} -eq 0 ]; then
  echo "ok   Laravel app test ([ -f artisan ]) only in laravel-env.sh and vite-build.yml"
else
  echo "FAIL Laravel app test: $(IFS=';'; echo "${laravel_problems[*]}")"
  fail=1
fi

# The action steps: one capture helper, no copies of it.
step_problems=()
steps=0
for f in ../actions/*/action.sh; do
  steps=$((steps + 1))
  name=${f#../actions/}
  grep -qxF 'source "$(dirname "$0")/../lib/capture.sh"' "$f" || step_problems+=("${name} does not source lib/capture.sh")
  grep -qE '^capture [a-z_]+ "\$\(dirname "\$0"\)/' "$f" || step_problems+=("${name} runs no script through capture")
  ! grep -qE 'mktemp|trap ' "$f" || step_problems+=("${name} keeps its own temp file or trap")
done
# Guards the selection: the four actions with a step.
[ "$steps" -eq 4 ] || step_problems+=("expected 4 action steps, found $steps")
if [ ${#step_problems[@]} -eq 0 ]; then
  echo "ok   action steps run their script through lib/capture.sh ($steps)"
else
  echo "FAIL action steps: $(IFS=';'; echo "${step_problems[*]}")"
  fail=1
fi

exit "$fail"
