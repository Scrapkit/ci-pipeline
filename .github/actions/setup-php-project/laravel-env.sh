#!/usr/bin/env bash
# The Laravel environment step of setup-php-project: gives a Laravel app (an
# `artisan` file; CONTEXT.md, the same test as vite-build.yml) a .env with an APP_KEY, which the runner never has, by
# copying .env.example and running `artisan key:generate`. Run from the project
# directory, after `composer install`.
#
# Does nothing for a project without artisan or one that already has a .env.
# A Laravel app with neither .env nor .env.example gets a warning instead: its
# tests would otherwise stop at "No application encryption key". A failing
# key:generate fails the step: the app does not boot.
set -euo pipefail

[ -f artisan ] || exit 0
[ -f .env ] && exit 0
if [ ! -f .env.example ]; then
  echo "::warning::Laravel app without .env or .env.example: no .env created, so there is no APP_KEY. Commit a .env.example, or create the .env before the tests run."
  exit 0
fi
cp .env.example .env
php artisan key:generate --force
