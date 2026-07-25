# Changelog

All notable changes to `Scrapkit/ci-pipeline` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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
