# Changelog

All notable changes to `Scrapkit/ci-pipeline` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.5.0] - 2026-12-26

### Added

- **Pest Matrix** (`pest-matrix.yml`): a Laravel package's Pest suite on every
  combination of OS, PHP, Laravel and dependency stability. Apps keep using
  Pest, on the one PHP version they declare.
- **Composer Audit** (`composer-audit.yml`): fails on a known security advisory
  or an abandoned package.
- **A catalog of the caller workflows**, `examples/catalog.json`: which project
  needs which workflow, under which file name, and which inputs are its own.
  The `add-ci-workflows` skill of `Scrapkit/engineering-kit` reads it.

### Changed

- **The caller examples are the standard callers**, ready to copy as they are.
  Each tool has its own file (Pest and Vitest both used `tests.yml`; Prettier
  is now `prettier.yml`), and they run on pushes to `main` too. Pest Browser no
  longer sets `database: "mariadb"`. Projects already set up are not affected.

## [2.4.5] - 2026-12-18

### Changed

- **The shared actions run their scripts through one helper.** The steps of
  Set up PHP project, Set up Node project, Changelog notes and Test database
  each kept their own copy of the same few lines: run the script, replay its
  errors and warnings as annotations, and write nothing when it fails. They now
  share `.github/actions/lib/capture.sh`. Behaviour is unchanged.

## [2.4.4] - 2026-12-18

### Added

- **Pest 5 is supported.** Pest and Pest Browser run Pest 5 (and
  `pest-plugin-browser` 5) as they run Pest 4, with no change to the workflows:
  the self-test now runs both on Pest 5 projects too. Pest 5 needs PHP 8.4,
  which a project requiring `^8.4` already gets. The Playwright known issue
  applies to `pest-plugin-browser` 5 as well: keep `playwright` below 1.66.

## [2.4.3] - 2026-12-18

### Changed

- **The default database tags are written out in one place.** The
  `database-version` input descriptions of Pest and Pest Browser now point to
  the README's Test database section, the only place that gives them (mariadb
  11, mysql 9.7, postgres 18). Behaviour is unchanged.
- **GitHub Release is in English, and its job has a name.** Comments, input
  descriptions and step names were in Italian. The check is now
  `<your job> / Create GitHub Release` instead of `<your job> / release`: if a
  branch protection rule requires it, require the new name.

## [2.4.2] - 2026-12-18

### Fixed

- **Rector Check works with Rector 2.9.** It ran Rector with
  `--output-format=github`, which Rector 2.9.0 removed (deprecated since 2.7),
  so the check failed on every project with Rector 2.9 or later. It now uses
  Rector's console output: the diff of each file Rector would change is in the
  job log, and no longer shows up as PR annotations. Any Rector 2 release works
  (the cache between runs still needs 2.6.3).

## [2.4.1] - 2026-12-17

### Changed

- **The PHP floor is written out in one place.** The `php-version` input
  descriptions, the README's input tables and the examples now say "never below
  the PHP floor" and point to the README's PHP version section, the only place
  that gives its value (8.3). Behaviour is unchanged.

## [2.4.0] - 2026-12-17

### Changed

- **The PHP and Node tools share their job.** PHPStan and Pint Check now call
  the internal `.github/workflows/_php-tool.yml`; ESLint, Prettier Check,
  Vitest and Playwright call `.github/workflows/_node-tool.yml`. Each holds the
  project setup once, and the public workflow says only which command to run.
  Inputs, setup and commands are the same as before; Playwright installs its
  browsers in the same step as the tests.
- **Their check names have one more level**, as Pest's did in 2.3.0: an ESLint
  run now shows up as `<your job> / ESLint / Run ESLint` (was
  `<your job> / Run ESLint`), and likewise `PHPStan / Run PHPStan`,
  `Pint Check / Run Pint Check`, `Prettier Check / Run Prettier Check`,
  `Vitest / Run Vitest Tests` and `Playwright / Run Playwright E2E Tests`. If a
  branch protection rule or ruleset requires these checks, update it to the
  new names. Don't call `_php-tool.yml` or `_node-tool.yml` directly: they are
  not part of the public interface.

## [2.3.0] - 2026-12-17

### Changed

- **Pest and Pest Browser share their jobs.** Both workflows now call the
  internal `.github/workflows/_pest.yml`, which holds the test database job and
  the test job once; the browser-only steps (Node, asset build, Chromium) run
  only for Pest Browser. Inputs, steps and results are the same as before.
- **Their check names have one more level.** A Pest run now shows up as
  `<your job> / Pest / Run Pest Tests` (was `<your job> / Run Pest Tests`), and
  Pest Browser as `<your job> / Pest Browser / Run Pest Browser Tests`; the same
  goes for "Resolve test database". If a branch protection rule or ruleset
  requires these checks, update it to the new names, or pull requests will wait
  for checks that never report. Don't call `_pest.yml` directly: it is not part
  of the public interface.

## [2.2.3] - 2026-12-17

### Changed

- **Node project setup in one shared action.** ESLint, Prettier Check, Vitest,
  Playwright, Vite Build and Pest Browser set Node up through
  `.github/actions/setup-node-project` (the Node version, `actions/setup-node`
  with its npm cache, `npm ci`), which replaces `resolve-node` and the steps each
  workflow repeated. The Node version and the installed packages are the same as
  before.
- **Shared actions run from outside the workspace.** The workflows move their
  checkout of `ci-pipeline` to the runner's temporary directory instead of
  deleting it after use, so the shared actions can use actions with post steps.
  The Composer cache of the PHP workflows now goes through `actions/cache`, which
  saves it at the end of a successful job (before, it was saved right after
  `composer install`, even when the tests then failed). The workflows need the
  GitHub-hosted runner layout: on a runner laid out otherwise the job stops with
  an error that says so (see Runners in the README).

## [2.2.2] - 2026-12-17

### Changed

- **Fallback PHP and Node versions kept in one place.** The `php-version` and
  `node-version` inputs now default to empty, which means the workflows' own
  fallback: PHP 8.4 and Node 26, as before, now set once in the shared actions
  instead of in every workflow. A project that leaves the inputs out runs on the
  same versions as before, and so does one that passes them; from now on the
  first follows the fallback when a release bumps it. The examples no longer
  pass these inputs, so a copied caller does not freeze today's fallback.

## [2.2.1] - 2026-12-17

### Changed

- **Pest, Pest Browser and Vite Build: the Laravel `.env` comes from the PHP
  project setup.** The shared action creates it (copy of `.env.example`, then
  `php artisan key:generate --force`) right after `composer install`, through
  its new `laravel-env` input, instead of a step repeated in each workflow.
  Nothing changes for a project that has a `.env.example`. A Laravel project
  with neither `.env` nor `.env.example` now gets a warning annotation, where
  before the step was skipped in silence and the tests stopped at "No
  application encryption key".

## [2.2.0] - 2026-12-17

### Added

- **Pest and Pest Browser: MySQL and PostgreSQL test databases.** `database`
  now takes `mysql` (default image `mysql:9.7`, the current LTS) and `postgres`
  (`postgres:18`, `DB_CONNECTION=pgsql`, user `postgres`) besides `mariadb`.
  Every engine serves a `testing` database on 127.0.0.1 at its standard port,
  with no password.
- **`database-version` input** on both workflows: the image tag of the
  database, to match production (`"11.4"`, `"8.4"`, `"17"`, …). Empty, the
  default, keeps the engine's default tag (`mariadb:11`, as before).

### Changed

- An unknown `database` value (a typo such as `postgress`) now fails the job
  with a clear message; it used to run the tests with no database. A
  `database-version` with `database: "none"` fails the same way.
- Both workflows run a short job, *Resolve test database*, before the tests:
  it describes the service through an internal action,
  `.github/actions/test-database`, checked out at the workflow's own commit,
  and the test job starts its one service from that. On private repositories
  GitHub bills it as a minute of its own.
- The tests run in one step, *Run Pest Tests* (or *Run Pest Browser Tests*),
  whatever the database; the `(MariaDB)` variant of the step is gone. Branch
  protection rules that require a job by name are unaffected; a new required
  check appears only if you list *Resolve test database* yourself.

## [2.1.1] - 2026-12-17

### Fixed

- **GitHub Release notes.** The section of the CHANGELOG was found with a
  regular expression built from the tag, and cut at the next `## ` line. Now:
  - a tag with build metadata (`v1.0.0+build.5`) finds its section; the `+`
    made the job fail;
  - a CHANGELOG with Windows (CRLF) line endings works; no section was found,
    and the job failed;
  - a `## ` line inside a fenced code block no longer ends the notes early;
  - the version links that close a Keep a Changelog file (`[1.0.0]: https://...`)
    no longer end up in the notes of the oldest release. Link definitions the
    notes use are kept.
- GitHub Release fails with its own message when the tag's section exists but is
  empty, instead of saying the section is missing.

### Changed

- GitHub Release takes the notes from an internal action,
  `.github/actions/changelog-notes`, checked out at the workflow's own commit
  like the PHP and Node ones, and tested on a set of changelog cases. Its
  inputs are unchanged; the job checks out `ci-pipeline` too, for a few
  seconds.

## [2.1.0] - 2026-12-17

### Changed

- **The fallback Node version is now 26**, the current LTS, instead of 22, in
  ESLint, Prettier Check, Vitest, Playwright, Vite Build and Pest Browser. It
  applies only to consumer projects that declare no Node version: to stay on
  22, add an `.nvmrc` with `22` or pass `node-version: "22"`.
- The Node workflows resolve the Node version through one shared action,
  `.github/actions/resolve-node`, checked out like the PHP one, and set Node up
  with `actions/setup-node@v6` instead of v5. Workflows that only run on Node
  now check out `ci-pipeline` too, for a few seconds.
- A `package.json` declaring its Node version in `devEngines.runtime` is now
  read.
- Prettier Check is now named `Prettier Check` and documented like the other
  workflows, and its example caller matches the README; its job name, and so
  its status check, is unchanged.
- The example callers pass `node-version: "26"`: copied as they were, they
  kept consumer projects on the old fallback.

### Fixed

- **A `package.json` with an `engines` field but no `engines.node`** (say only
  `engines.npm`) was passed to setup-node as the declared Node version: finding
  none, setup-node warned and left the runner's preinstalled Node in place,
  ignoring the fallback. Such a project now runs on the fallback Node version.
- Prettier Check did the same with any `package.json` containing `"node"`, such
  as one depending on `@types/node`. It now resolves the version like the
  other workflows.

## [2.0.2] - 2026-12-17

### Fixed

- **One Composer cache key everywhere.** PHPStan, Pest, Pest Browser and Vite
  Build hashed only `composer.lock`: in a project without one, the key
  collapsed to its restore prefix and froze a stale cache, the bug Pint Check
  and Rector Check had already fixed. Every workflow now hashes `composer.json`
  too and keeps one cache per PHP version, which PHPStan, Pint Check and
  Rector Check did not. The first run after upgrading starts with an empty
  Composer cache.

### Changed

- `.github/actions/resolve-php` becomes `.github/actions/setup-php-project`:
  besides picking the PHP version it installs PHP and the Composer
  dependencies, so the six PHP workflows share one setup instead of six
  copies. It is internal: no workflow input changes.
- Pint Check and Rector Check install with `--no-progress`, like the other
  workflows.
- The Composer cache is saved right after `composer install`, not at the end
  of the job, so a run whose tests fail still saves it.

## [2.0.1] - 2026-12-17

### Changed

- `actions/checkout`, `actions/cache` and `actions/setup-node` move from v4 to
  v5, which run on Node 24. The v4 releases target Node 20, which GitHub
  deprecated: every run warned and forced them onto Node 24 anyway.
  setup-node v5 also turns npm caching on by itself when `package.json` has a
  `packageManager` field; the workflows already set `cache: npm`, so nothing
  changes for them.
- This repository's own release pipeline calls `github-release.yml@v2`.

## [2.0.0] - 2026-12-17

The PHP version every workflow runs on is now picked one way, and never below
a supported branch. Moving from `@v1` to `@v2` can turn a green pipeline red:
read **Changed** first. A project that has to stay on an older PHP stays on
`@v1`, which keeps the 1.x behaviour.

### Changed

- **PHP floor: nothing runs below 8.3.** A project declaring `^8.1` ran on
  8.1, end of life since December 2025; it now runs on 8.3. Test suites can
  surface deprecations, and a `composer.lock` with a package capped below 8.3
  fails to install. Every raise prints a warning annotation that names the
  floor and points back to `@v1`. The floor moves only with a major release.
- **Fallback PHP version is 8.4 everywhere.** It was 8.3 for Pint Check,
  Rector Check, Pest and Vite Build. It applies only when `composer.json`
  declares no PHP.
- **Pest, Pest Browser and Vite Build read the newest branch.** They took the
  first version in `require.php`, so `^7.4 || ^8.1` ran on 7.4; it now gives
  8.1, raised to the floor. PHPStan took the first version too, and now also
  drops upper bounds (`>= 8.4 < 8.6` gives 8.4, not 8.6).
- All six workflows that set up PHP (Pint Check, Rector Check, PHPStan, Pest,
  Pest Browser, Vite Build) follow the same rules, described in the README's
  "PHP version" section.
- The documented refs move to `@v2`.

### Added

- `.github/actions/resolve-php`, the one place the PHP version is picked. The
  workflows check it out at their own commit (`job.workflow_sha`) into
  `.ci-pipeline`, so a pinned workflow never runs a newer copy of the action.
  This relies on contexts GitHub Enterprise Server does not have. See
  [ADR 0001](docs/adr/0001-shared-action-checked-out-at-workflow-sha.md).
- `self-test.yml`, testing the action's cases and running Pint Check end to
  end on a fixture project, on pushes and PRs that touch `.github/` or `tests/`.

## [1.2.0] - 2026-12-17

### Added

- **`rector-check.yml`** — runs `rector process --dry-run` against a PHP
  project and fails when Rector would change something. It never writes to the
  project: changes are applied locally with `vendor/bin/rector`. Findings show
  up as PR annotations (`--output-format=github`), so the project needs Rector
  2.0.10 or later.

  Rector's cache is persisted between runs, so only changed files are
  re-parsed — from Rector 2.6.3, the first release that keeps a file cache on
  CI. The default `cache-directory` is where Rector caches when `rector.php`
  says nothing; a project that sets `withCache(cacheDirectory: ...)` passes the
  same path.

  The PHP version comes from `composer.json#config.platform.php`, else the
  highest version `require.php` allows, else the `php-version` fallback (`8.3`).
  See [`examples/caller-rector-check.yml`](examples/caller-rector-check.yml).

### Fixed

- **`pint-check.yml`** picked the wrong PHP version for two kinds of
  `require.php` constraint. An upper bound written with a space (`>= 8.1 < 8.4`)
  was kept, so the job set up 8.4, a version the project excludes. A bare major
  (`^7.4 || ^8`) was skipped, so the job fell back to end-of-life 7.4. Both now
  resolve as intended: 8.1 and 8.0. Rector Check shares the same logic.

## [1.1.0] - 2026-07-25

### Added

- **`github-release.yml`** — opens the GitHub Release for the pushed tag, with
  the notes taken from the tag's own CHANGELOG section. Every package was
  keeping the "one Release per tag" rule by hand, which is how `engineering-kit`
  v2.0.0 ended up tagged but unreleased. A tag whose version has no CHANGELOG
  section fails the job instead of publishing a release with no notes.

  Both heading conventions in use are accepted: `## [1.2.3] - date` and
  `## v1.2.3 - date`, with or without the date.

  The caller grants `permissions: contents: write` and filters on `v*.*.*` — a
  repository that also publishes a moving major tag must not try to release it.
  See [`examples/caller-github-release.yml`](examples/caller-github-release.yml).

## [1.0.1] - 2026-07-25

### Fixed

- The usage examples in the workflow header comments still showed `@main`. They
  are the copy-paste source, so they pointed newcomers straight back at the
  moving branch this release exists to get away from.

## [1.0.0] - 2026-07-25

First stable release. No workflow changes — the nine reusable workflows are
frozen as they stand, so consumers can pin a major instead of tracking `main`.

### Added

- `CHANGELOG.md`, and the `v1` moving major tag consumers should reference.

### Changed

- **Consumers should now pin `@v1`, not `@main`.** Until this release the
  workflows were only reachable through the default branch, so every push to
  `ci-pipeline` reached every consumer's CI at once, with no way to hold a
  known-good version.

  ```yaml
  # before
  uses: Scrapkit/ci-pipeline/.github/workflows/pest.yml@main
  # after
  uses: Scrapkit/ci-pipeline/.github/workflows/pest.yml@v1
  ```

  `v1` moves forward with every backward-compatible release; `v1.0.0` and the
  later exact tags stay put for anyone who wants to freeze completely. A change
  that breaks an existing caller — a removed input, a new required input, a
  changed default — lands on `v2` and leaves `v1` alone.

### Frozen public API

The workflow filenames and their inputs are the contract:

| Workflow | Inputs |
| --- | --- |
| `pest.yml` | `working-directory`, `php-version`, `database`, `mariadb` |
| `pest-browser.yml` | `working-directory`, `php-version`, `node-version`, `database`, `suite-path`, `mariadb` |
| `phpstan.yml` | `working-directory`, `php-version` |
| `pint-check.yml` | `working-directory`, `php-version` |
| `js-eslint.yml` | `working-directory`, `node-version`, `max-warnings` |
| `prettier-check.yml` | `working-directory`, `node-version` |
| `vitest.yml` | `working-directory`, `node-version` |
| `vite-build.yml` | `working-directory`, `node-version`, `php-version`, `build-script`, `type-check-script` |
| `playwright.yml` | `working-directory`, `node-version` |
