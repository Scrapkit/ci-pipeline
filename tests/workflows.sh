#!/usr/bin/env bash
# Every workflow that runs on PHP (it has a php-version input) must set PHP up
# through the shared action, passing that input as the fallback, empty by
# default so the action's own fallback PHP version applies, and never
# install PHP or Composer packages itself. The workflows that boot the Laravel
# app (pest, pest-browser, vite-build) ask the action for the Laravel
# environment; the others, checks among them, never do. No workflow creates the
# .env itself.
#
# Every workflow that runs on Node (it has a node-version input) must resolve
# its Node version through the shared action, passing that input as the
# fallback, empty by default like php-version, then set Node up with the one setup-node step below, after the
# ci-pipeline checkout is gone (setup-node has a post step, which can't run
# from inside .ci-pipeline: docs/adr/0001).
#
# The GitHub Release workflow must take its notes from the shared action and
# never parse the changelog itself.
#
# Every workflow that runs a test database (it has a database-version input)
# must describe it with the shared action, in the database job below, build
# its one service from that job's outputs, word for word, and pass the DB_*
# variables only through the connection output.
#
# All four actions are checked out at the workflow's own commit.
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

# The database job and the test job's service of every test database
# workflow, word for word.
database_job='  database:
    name: Resolve test database
    runs-on: ubuntu-latest
    timeout-minutes: 5
    permissions:
      contents: read
    outputs:
      image: ${{ steps.database.outputs.image }}
      ports: ${{ steps.database.outputs.ports }}
      options: ${{ steps.database.outputs.options }}
      env: ${{ steps.database.outputs.env }}
      connection: ${{ steps.database.outputs.connection }}
    steps:
      - name: Checkout ci-pipeline
        uses: actions/checkout@v5
        with:
          repository: ${{ job.workflow_repository }}
          ref: ${{ job.workflow_sha }}
          path: .ci-pipeline
          sparse-checkout: .github/actions/
          sparse-checkout-cone-mode: false
          persist-credentials: false

      - name: Resolve test database
        id: database
        uses: ./.ci-pipeline/.github/actions/test-database
        with:
          database: ${{ inputs.database }}
          version: ${{ inputs.database-version }}'
database_service='    needs: database
    services:
      # An empty image (database "none") makes GitHub Actions skip the service.
      database:
        image: ${{ needs.database.outputs.image }}
        env: ${{ fromJSON(needs.database.outputs.env) }}
        ports: ${{ fromJSON(needs.database.outputs.ports) }}
        options: ${{ needs.database.outputs.options }}'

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
  grep -qE 'key:generate|\.env\.example' "$wf" && problems+=("creates the Laravel .env itself")
  case "$wf" in
    pest.yml | pest-browser.yml | vite-build.yml)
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
  grep -A4 '^      node-version:' "$wf" | grep -qx '        default: ""' || problems+=("node-version default is not empty")
  grep -qx '          fallback: ${{ inputs.node-version }}' "$wf" || problems+=("does not pass node-version as the fallback")
  report "node $wf"
done
if [ "$checked" -eq 0 ]; then
  echo "FAIL no workflow has a node-version input"
  fail=1
fi

checked=0
for wf in $(grep -lx '      database-version:' *.yml); do
  checked=$((checked + 1))
  problems=()
  [[ "$(cat "$wf")" == *"$database_job"* ]] || problems+=("database job differs from the shared one")
  [[ "$(cat "$wf")" == *"$database_service"* ]] || problems+=("service differs from the shared one")
  [ "$(grep -c '^    services:' "$wf")" -eq 1 ] || problems+=("does not declare exactly one services block")
  grep -qE 'image: (mariadb|mysql|postgres)|DB_CONNECTION:' "$wf" && problems+=("sets up a database itself")
  grep -q 'env: ${{ fromJSON(needs.database.outputs.connection) }}' "$wf" || problems+=("does not pass the connection to the tests")
  grep -A4 '^      database:' "$wf" | grep -q 'type: string' || problems+=("has no database input")
  report "db   $wf"
done
if [ "$checked" -lt 3 ]; then
  echo "FAIL fewer than three workflows have a database-version input"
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
