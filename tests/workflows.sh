#!/usr/bin/env bash
# Every workflow that runs on PHP (it has a php-version input) must set PHP up
# through the shared action, with the same fallback PHP version, and never
# install PHP or Composer packages itself.
#
# Every workflow that runs on Node (it has a node-version input) must resolve
# its Node version through the shared action, with the same fallback Node
# version, then set Node up with the one setup-node step below, after the
# ci-pipeline checkout is gone (setup-node has a post step, which can't run
# from inside .ci-pipeline: docs/adr/0001).
#
# The GitHub Release workflow must take its notes from the shared action and
# never parse the changelog itself.
#
# All three actions are checked out at the workflow's own commit.
set -uo pipefail
cd "$(dirname "$0")/../.github/workflows"
fail=0

# The setup-node step of every Node workflow, word for word.
setup_node='      - name: Setup Node.js
        uses: actions/setup-node@v6
        with:
          node-version: ${{ steps.node.outputs.version }}
          node-version-file: ${{ steps.node.outputs.file }}
          cache: npm
          cache-dependency-path: ${{ inputs.working-directory }}/package-lock.json'

checkout_problems() { # checkout_problems <workflow>: appends to problems
  grep -q 'ref: ${{ job.workflow_sha }}' "$1" || problems+=("does not check out ci-pipeline at job.workflow_sha")
  grep -q 'sparse-checkout-cone-mode: false' "$1" || problems+=("checks out more than .github/actions/")
  grep -q 'run: rm -rf .ci-pipeline' "$1" || problems+=("leaves .ci-pipeline in the workspace")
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

checked=0
for wf in $(grep -l '^      php-version:' *.yml); do
  checked=$((checked + 1))
  problems=()
  grep -q 'uses: ./.ci-pipeline/.github/actions/setup-php-project' "$wf" || problems+=("does not use the setup-php-project action")
  grep -q 'shivammathur/setup-php' "$wf" && problems+=("sets up PHP itself")
  grep -q 'composer install' "$wf" && problems+=("installs Composer packages itself")
  checkout_problems "$wf"
  grep -A4 '^      php-version:' "$wf" | grep -q 'default: "8.4"' || problems+=("php-version default is not 8.4")
  report "php  $wf"
done
# Guards the selection itself: if the input is renamed, nothing is checked.
if [ "$checked" -eq 0 ]; then
  echo "FAIL no workflow has a php-version input"
  fail=1
fi

checked=0
for wf in $(grep -l '^      node-version:' *.yml); do
  checked=$((checked + 1))
  problems=()
  grep -q 'uses: ./.ci-pipeline/.github/actions/resolve-node' "$wf" || problems+=("does not use the resolve-node action")
  grep -qE '\.nvmrc|[^.a-z]\.node-version|"(engines|node)"' "$wf" && problems+=("resolves the Node version itself")
  [ "$(grep -c 'uses: actions/setup-node@' "$wf")" -eq 1 ] || problems+=("does not set Node up exactly once")
  [[ "$(cat "$wf")" == *"$setup_node"* ]] || problems+=("setup-node step differs from the shared one")
  grep -q 'run: npm ci$' "$wf" || problems+=("does not install with npm ci")
  checkout_problems "$wf"
  resolve=$(line_of "$wf" 'uses: ./.ci-pipeline/.github/actions/resolve-node')
  remove=$(line_of "$wf" 'run: rm -rf .ci-pipeline')
  setup=$(line_of "$wf" 'uses: actions/setup-node@')
  [ "$resolve" -lt "$remove" ] && [ "$remove" -lt "$setup" ] || problems+=("not in the order resolve-node, remove .ci-pipeline, setup-node")
  grep -A4 '^      node-version:' "$wf" | grep -q 'default: "26"' || problems+=("node-version default is not 26")
  report "node $wf"
done
if [ "$checked" -eq 0 ]; then
  echo "FAIL no workflow has a node-version input"
  fail=1
fi

problems=()
wf=github-release.yml
grep -q 'uses: ./.ci-pipeline/.github/actions/changelog-notes' "$wf" || problems+=("does not use the changelog-notes action")
grep -qE '\b(awk|sed)\b' "$wf" && problems+=("parses the changelog itself")
checkout_problems "$wf"
code=$(line_of "$wf" 'name: Checkout code')
ours=$(line_of "$wf" 'path: .ci-pipeline')
[ "$code" -gt 0 ] && [ "$code" -lt "$ours" ] || problems+=("checks out the code after ci-pipeline, which removes it")
report "notes $wf"

exit "$fail"
