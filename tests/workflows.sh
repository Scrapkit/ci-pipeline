#!/usr/bin/env bash
# Every workflow that sets up PHP must resolve its version through the shared
# action, checked out at its own commit, with the same fallback PHP version.
set -uo pipefail
cd "$(dirname "$0")/../.github/workflows"
fail=0
for wf in $(grep -l 'shivammathur/setup-php' *.yml); do
  problems=()
  grep -q 'uses: ./.ci-pipeline/.github/actions/resolve-php' "$wf" || problems+=("does not use the resolve-php action")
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
exit "$fail"
