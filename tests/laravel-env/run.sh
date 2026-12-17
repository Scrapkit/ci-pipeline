#!/usr/bin/env bash
# Runs the laravel-env script of setup-php-project against every case in this
# directory, on a copy of the case's `project` folder, with bin/php standing in
# for PHP running artisan. A case may have:
#   - expected-env: the .env the project must end up with (none: no .env);
#   - warning: text a ::warning:: line must contain (none: no warning);
#   - status: `error` when artisan fails as an app that does not boot, so the
#     script must fail too (none: artisan works and the script must succeed).
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
script="$here/../../.github/actions/setup-php-project/laravel-env.sh"
fail=0
for case in "$here"/*/; do
  name=$(basename "$case")
  [ "$name" = bin ] && continue
  work=$(mktemp -d)
  cp -R "$case/project/." "$work"
  fails=$([ -f "$case/status" ] && echo 1 || true)
  if log=$(cd "$work" && PATH="$here/bin:$PATH" FAKE_ARTISAN_FAILS="$fails" bash "$script" 2>&1); then
    status=ok
  else
    status=error
  fi
  problems=()
  want_status=$([ -f "$case/status" ] && cat "$case/status" || echo ok)
  [ "$status" = "$want_status" ] || problems+=("status $status, want $want_status")
  if [ -f "$case/expected-env" ]; then
    cmp -s "$work/.env" "$case/expected-env" || problems+=(".env differs: $(cat "$work/.env" 2>/dev/null || echo missing)")
  elif [ "$want_status" = ok ] && [ -e "$work/.env" ]; then
    problems+=(".env created")
  fi
  if [ -f "$case/warning" ]; then
    grep '^::warning' <<<"$log" | grep -qF -- "$(cat "$case/warning")" || problems+=("no warning saying \"$(cat "$case/warning")\"")
  elif grep -q '^::warning' <<<"$log"; then
    problems+=("unexpected warning")
  fi
  rm -rf "$work"
  if [ ${#problems[@]} -eq 0 ]; then echo "ok   $name"; else echo "FAIL $name: $(IFS=';'; echo "${problems[*]}")"; fail=1; fi
done
exit "$fail"
