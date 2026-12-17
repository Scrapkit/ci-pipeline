#!/usr/bin/env bash
# Every workflow that runs on PHP (it has a php-version input) must set PHP up
# through the shared action, checked out at its own commit, with the same
# fallback PHP version, and never install PHP or Composer packages itself.
set -uo pipefail
cd "$(dirname "$0")/../.github/workflows"
fail=0
checked=0
for wf in $(grep -l '^      php-version:' *.yml); do
  checked=$((checked + 1))
  problems=()
  grep -q 'uses: ./.ci-pipeline/.github/actions/setup-php-project' "$wf" || problems+=("does not use the setup-php-project action")
  grep -q 'shivammathur/setup-php' "$wf" && problems+=("sets up PHP itself")
  grep -q 'composer install' "$wf" && problems+=("installs Composer packages itself")
  grep -q 'ref: ${{ job.workflow_sha }}' "$wf" || problems+=("does not check out ci-pipeline at job.workflow_sha")
  grep -q 'sparse-checkout-cone-mode: false' "$wf" || problems+=("checks out more than .github/actions/")
  grep -q 'run: rm -rf .ci-pipeline' "$wf" || problems+=("leaves .ci-pipeline in the workspace")
  grep -A4 '^      php-version:' "$wf" | grep -q 'default: "8.4"' || problems+=("php-version default is not 8.4")
  if [ ${#problems[@]} -eq 0 ]; then
    echo "ok   $wf"
  else
    echo "FAIL $wf: $(IFS=';'; echo "${problems[*]}")"
    fail=1
  fi
done
# Guards the selection itself: if the input is renamed, nothing is checked.
if [ "$checked" -eq 0 ]; then
  echo "FAIL no workflow has a php-version input"
  fail=1
fi
exit "$fail"
