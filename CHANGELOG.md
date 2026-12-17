# Changelog

All notable changes to `Scrapkit/ci-pipeline` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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
