# ci-pipeline

Reusable **GitHub Actions** workflows for Scrapkit projects (Laravel + React/Inertia +
TypeScript). Centralizing CI here keeps every project's pipeline consistent and updated
from one place. Each project keeps its own tooling config (ESLint, Prettier, …); these
workflows just _run_ it.

## Workflows

| Workflow       | File                                                                            | Description                                                                                       |
| -------------- | -------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- |
| JS ESLint      | [`.github/workflows/js-eslint.yml`](.github/workflows/js-eslint.yml)             | Installs deps and runs ESLint against a JS/TS project (`workflow_call`).                          |
| Vitest         | [`.github/workflows/vitest.yml`](.github/workflows/vitest.yml)                   | Installs deps and runs Vitest tests against a JS/TS project (`workflow_call`).                    |
| Pest           | [`.github/workflows/pest.yml`](.github/workflows/pest.yml)                       | Installs deps and runs the Pest test suite against a PHP project (`workflow_call`).               |
| Pest Matrix    | [`.github/workflows/pest-matrix.yml`](.github/workflows/pest-matrix.yml)         | Runs a Laravel package's Pest suite on every OS, PHP, Laravel and stability it supports (`workflow_call`). |
| Playwright     | [`.github/workflows/playwright.yml`](.github/workflows/playwright.yml)           | Installs deps + browsers and runs Playwright E2E tests against a JS/TS project (`workflow_call`). |
| Prettier Check | [`.github/workflows/prettier-check.yml`](.github/workflows/prettier-check.yml)   | Installs deps and runs `prettier --check` against the project (`workflow_call`).                  |
| Pint Check     | [`.github/workflows/pint-check.yml`](.github/workflows/pint-check.yml)           | Installs deps and runs Laravel Pint in `--test` mode against a PHP project (`workflow_call`).      |
| Rector Check   | [`.github/workflows/rector-check.yml`](.github/workflows/rector-check.yml)       | Installs deps and runs Rector in `--dry-run` mode against a PHP project (`workflow_call`).         |
| PHPStan        | [`.github/workflows/phpstan.yml`](.github/workflows/phpstan.yml)                 | Installs Composer deps and runs PHPStan against a PHP project (`workflow_call`).                  |
| Composer Audit | [`.github/workflows/composer-audit.yml`](.github/workflows/composer-audit.yml)   | Installs Composer deps and runs `composer audit` against a PHP project (`workflow_call`).         |
| Vite Build     | [`.github/workflows/vite-build.yml`](.github/workflows/vite-build.yml)           | Installs deps and runs the production Vite build + type check (`workflow_call`).                  |
| Pest Browser   | [`.github/workflows/pest-browser.yml`](.github/workflows/pest-browser.yml)       | Installs PHP + Node deps, builds assets, installs Chromium and runs a Pest v4 or v5 browser suite (`workflow_call`). |
| GitHub Release | [`.github/workflows/github-release.yml`](.github/workflows/github-release.yml)   | Opens the GitHub Release for the pushed tag, with the notes taken from the CHANGELOG (`workflow_call`).        |

Reference a workflow by its moving major tag (`@v2`); pin an exact release
(`@v2.0.0`) only when you need to hold one back.

Some workflows run their jobs through an internal workflow, shared with others of
their family: Pest and Pest Browser through `_pest.yml`, PHPStan, Pint Check and
Composer Audit through `_php-tool.yml`, ESLint, Prettier Check, Vitest and Playwright through
`_node-tool.yml`. Call the public workflow, never a file whose name starts with
`_`: its inputs may change in any release. Their checks have one more level,
named after the public workflow, e.g. `<your job> / ESLint / Run ESLint`.

## Caller workflows and their catalog

The files in [`examples/`](examples) are the standard caller workflows: a consumer
project copies them as they are, one file per tool, and adds only the inputs it needs
under `with:`. They run on pushes to `main` and on pull requests, when a file that
matters to the tool changes.

[`examples/catalog.json`](examples/catalog.json) says which project needs which. The
`/engineering-kit:add-ci-workflows` skill of
[`Scrapkit/engineering-kit`](https://github.com/Scrapkit/engineering-kit) reads it, at
the latest major tag, to add the missing callers and align the existing ones. Each
entry has:

| Field | Meaning |
| --- | --- |
| `workflow` | The reusable workflow. |
| `example` | The caller to copy. |
| `target` | Its file name in the project's `.github/workflows/`. When two entries share one, the first whose condition holds takes it. |
| `when` | The condition; every key given must hold. `composerAny`, `composerAll`, `npmAny`: direct dependencies, dev ones included. `npmScripts`: scripts of `package.json`. `files`, `filesNone`: files present, absent. `versionTags`: the repository has `vX.Y.Z` tags. |
| `inputs` | The inputs that belong to the project and survive an alignment. Any other goes back to the workflow's default. |
| `expectedFor` | `php` or `node`: the tool is part of the standard for projects with a `composer.json` or a `package.json`, so its absence is worth reporting. |
| `notes` | How to choose the inputs. |

A new public workflow needs its example and its entry here: `tests/catalog.sh` fails
without them.

## Runners

The workflows run on GitHub-hosted runners (`ubuntu-latest`). Each job checks this
repository out at the workflow's own commit and runs its shared actions from the
runner's temporary directory, outside the consumer project's workspace (see
[ADR 0001](docs/adr/0001-shared-action-checked-out-at-workflow-sha.md)). So they need
GitHub.com (not GitHub Enterprise Server), this repository to stay public, and the
GitHub-hosted runner layout, with `RUNNER_TEMP` at `$GITHUB_WORKSPACE/../../_temp`: on
a runner laid out otherwise the job stops at its "Move ci-pipeline out of the
workspace" step, with an error that says so.

## PHP version

Every workflow that sets up PHP (Pint Check, Rector Check, PHPStan, Composer Audit,
Pest, Pest Browser, Vite Build for Laravel projects), except Pest Matrix, picks the version the same way:

1. **Declared PHP version** — `composer.json#config.platform.php` if set, else the
   lowest version of the newest branch `require.php` allows. `^8.3 || ^8.5` gives
   8.5, `>= 8.4 < 8.6` gives 8.4.
2. **Fallback PHP version** — **8.4**, when the project declares none; bumped by
   hand with a release. A project can pick another with the `php-version` input;
   left empty, the default, the workflows' own applies.
3. **PHP floor** — nothing runs below **8.3**: a lower version is raised to it, with
   a warning annotation on the run. The floor moves only with a new major (`v3`, …),
   never under a pinned major.

An app that runs on one server declares the server's version as
`config.platform.php`, and its CI follows it.

A project that has to stay on an older PHP stays on `@v1`. The logic lives in
[`.github/actions/setup-php-project`](.github/actions/setup-php-project), which also
installs PHP and the Composer dependencies (and, for the workflows that boot a
Laravel app — Pest, Pest Browser, Vite Build — creates the `.env`), and which the
workflows check out at their own commit — see
[ADR 0001](docs/adr/0001-shared-action-checked-out-at-workflow-sha.md).

## Node version

Every workflow that runs on Node (ESLint, Prettier Check, Vitest, Playwright, Vite
Build, Pest Browser) picks the version the same way:

1. **Declared Node version** — from the first of `.nvmrc`, `.node-version`, and a
   `package.json` that names a Node version in `volta.node`, `devEngines.runtime`
   (the `node` entry), `engines.node` or `volta.extends`. Ranges and aliases
   (`>=24`, `lts/*`) are resolved by `actions/setup-node`.
2. **Fallback Node version** — **26**, the current LTS, when the project
   declares none; bumped with a release when the next LTS comes out. A project
   can pick another with the `node-version` input; left empty, the default, the
   workflows' own applies. A `package.json` with only `engines.npm`, or
   `@types/node` in its dependencies, declares none.

The logic lives in [`.github/actions/setup-node-project`](.github/actions/setup-node-project),
checked out like the PHP action, which also installs Node with `actions/setup-node`,
through its npm cache, and the project's dependencies with `npm ci` (a
`package-lock.json` is required).

## Using the ESLint workflow

In a consumer project, copy [`examples/caller-eslint.yml`](examples/caller-eslint.yml) to
`.github/workflows/lint.yml`.

The project just needs its own ESLint setup — `eslint` and its config/plugins in
`devDependencies`, plus an `eslint.config.js`. The workflow runs `npm ci` and
`npx eslint .` for you.

### Inputs

| Input               | Default | Description                                                                                                      |
| ------------------- | ------- | ---------------------------------------------------------------------------------------------------------------- |
| `working-directory` | `.`     | Directory to lint (contains `package.json` / lockfile).                                                          |
| `node-version`      | empty  | Fallback Node version, used only when the project declares none; empty for the workflows' own (see [Node version](#node-version)). |
| `max-warnings`      | `0`     | Max ESLint warnings allowed before the job fails.                                                                |

## Using the Vitest workflow

In a consumer project, copy [`examples/caller-vitest.yml`](examples/caller-vitest.yml) to
`.github/workflows/vitest.yml`.

The project just needs its own Vitest setup — `vitest` in `devDependencies`, plus an
optional `vitest.config.ts`. The workflow runs `npm ci` and `npx vitest run` for you.

### Inputs

| Input               | Default | Description                                                                                                      |
| ------------------- | ------- | ---------------------------------------------------------------------------------------------------------------- |
| `working-directory` | `.`     | Directory to test (contains `package.json` / lockfile).                                                          |
| `node-version`      | empty  | Fallback Node version, used only when the project declares none; empty for the workflows' own (see [Node version](#node-version)). |

## Using the Pest workflow

In a consumer project, copy [`examples/caller-pest.yml`](examples/caller-pest.yml) to
`.github/workflows/pest.yml`.

The project just needs its own Pest setup — `pestphp/pest` (v4 or v5) in
`require-dev`, plus its `tests/Pest.php` / `phpunit.xml`. Pest 5 needs PHP 8.4,
so its `require.php` (`^8.4`) already gives 8.4 (see [PHP version](#php-version)). The workflow runs `composer install`
and `vendor/bin/pest --parallel` for you. For Laravel projects (an `artisan`
file is present) without a `.env` it also creates one from `.env.example` and
runs `php artisan key:generate`, so the suite has an `APP_KEY` without committing
one. A Laravel project with neither file gets a warning annotation instead.

If the suite needs a real database, pass `database` (`mariadb`, `mysql` or
`postgres`): the job starts that service with a `testing` database — matching
Sail's testing-database convention — and points the `DB_*` env vars at it. See
[Test database](#test-database). Keep in mind that real environment variables
always win over non-forced `<env>` entries in `phpunit.xml`.

#### Test database

| `database` | Image (default tag)   | `DB_CONNECTION` | Port   | User       |
| ---------- | --------------------- | --------------- | ------ | ---------- |
| `mariadb`  | `mariadb` (`11`)      | `mariadb`       | `3306` | `root`     |
| `mysql`    | `mysql` (`9.7`, LTS)  | `mysql`         | `3306` | `root`     |
| `postgres` | `postgres` (`18`)     | `pgsql`         | `5432` | `postgres` |

Every engine serves a `testing` database on `127.0.0.1`, with no password. To
match the version you run in production, pass `database-version` with an image
tag of the engine (for example `"11.4"`, `"8.4"` or `"17"`); left empty, the
default tag above is used, and it moves only with a release of these workflows.
An unknown `database`, or a `database-version` with `database: "none"`, fails
the job with a clear message.

With `database: "none"` (the default) no service starts and no `DB_*` variable
is set, so `phpunit.xml` keeps full control. A small job, *Resolve test
database*, runs first in either case: it describes the service the test job
starts (a job's services can't come from a shared action).

The checks show up as `<your job> / Pest / Run Pest Tests` and
`<your job> / Pest / Resolve test database` (before 2.3.0 they had no `Pest`
level): if a branch protection rule requires them, require these names.

### Inputs

| Input               | Default | Description                                                                        |
| ------------------- | ------- | ---------------------------------------------------------------------------------- |
| `working-directory` | `.`     | Directory to test (contains `composer.json` / `composer.lock`).                    |
| `php-version` | empty | Fallback PHP version, used when `composer.json` declares none; empty for the workflows' own (see [PHP version](#php-version)). The declared PHP version wins (`config.platform.php`, else the newest branch `require.php` allows), and nothing runs below the [PHP floor](#php-version). |
| `database`          | `none`  | `mariadb`, `mysql` or `postgres` to start that service with a `testing` database (see [Test database](#test-database)). |
| `database-version`  | (empty) | Image tag of the database; empty for the engine's default.                         |

## Using the Pest Matrix workflow

In a consumer project, copy [`examples/caller-pest-matrix.yml`](examples/caller-pest-matrix.yml) to
`.github/workflows/pest.yml`.

For Laravel **packages**, which must work on every version they support. An app runs on
one PHP version, its server's, and calls [Pest](#using-the-pest-workflow) instead.

The project needs `pestphp/pest` and `orchestra/testbench` in `require-dev`. For each
combination the workflow runs `composer update` with the given stability, held to that
Laravel version and the Testbench that goes with it (Laravel's major minus two), then
`vendor/bin/pest --ci`. The package's own constraints still apply: `prefer-lowest`
installs the lowest versions it declares. A committed `composer.lock` is not used.

The matrix takes its PHP versions from `php`, not from `composer.json`: set `php` and
`laravel` when the package does not support every default. The first job that fails
cancels the others. No test database is started.

The checks show up as `<your job> / PHP 8.4 - Laravel 13.* - prefer-stable - ubuntu-latest`,
one per combination.

### Inputs

Every list is a string holding a JSON array, e.g. `php: '["8.5", "8.4"]'`.

| Input | Default | Description |
| --- | --- | --- |
| `working-directory` | `.` | Directory to test (contains `composer.json`). |
| `php` | `["8.5", "8.4", "8.3"]` | PHP versions. |
| `laravel` | `["13.*", "12.*"]` | Laravel versions, each as `<major>.*`. |
| `os` | `["ubuntu-latest", "windows-latest"]` | GitHub-hosted runners. |
| `stability` | `["prefer-lowest", "prefer-stable"]` | Composer stabilities. |

## Using the Playwright workflow

In a consumer project, copy [`examples/caller-playwright.yml`](examples/caller-playwright.yml) to
`.github/workflows/e2e.yml`.

The project just needs its own Playwright setup — `@playwright/test` in
`devDependencies`, plus a `playwright.config.ts`. The workflow runs `npm ci`,
`npx playwright install --with-deps` and `npx playwright test` for you.

### Inputs

| Input               | Default | Description                                                                                                      |
| ------------------- | ------- | ---------------------------------------------------------------------------------------------------------------- |
| `working-directory` | `.`     | Directory to test (contains `package.json` / lockfile).                                                          |
| `node-version`      | empty  | Fallback Node version, used only when the project declares none; empty for the workflows' own (see [Node version](#node-version)). |

## Using the Prettier workflow

In a consumer project, copy [`examples/caller-prettier-check.yml`](examples/caller-prettier-check.yml) to
`.github/workflows/prettier.yml`.

The project just needs its own Prettier setup — `prettier` in `devDependencies`,
plus its config (`.prettierrc`, `prettier.config.js`, …). The workflow runs
`npm ci` and `npx prettier --check .` for you.

### Inputs

| Input               | Default | Description                                                                                                        |
| ------------------- | ------- | ------------------------------------------------------------------------------------------------------------------ |
| `working-directory` | `.`     | Directory to check (contains `package.json` / lockfile).                                                            |
| `node-version`      | empty  | Fallback Node version, used only when the project declares none; empty for the workflows' own (see [Node version](#node-version)). |

## Using the Pint workflow

In a consumer project, copy [`examples/caller-pint-check.yml`](examples/caller-pint-check.yml) to
`.github/workflows/pint.yml`.

The project just needs its own Pint setup — `laravel/pint` in `require-dev`, plus an
optional `pint.json`. The workflow runs `composer install` and
`./vendor/bin/pint --test` for you (check-only: it fails on style violations without
modifying files).

### Inputs

| Input | Default | Description |
| --- | --- | --- |
| `working-directory` | `.` | Directory to check (contains `composer.json` / lockfile). |
| `php-version` | empty | Fallback PHP version, used when `composer.json` declares none; empty for the workflows' own (see [PHP version](#php-version)). The declared PHP version wins (`config.platform.php`, else the newest branch `require.php` allows), and nothing runs below the [PHP floor](#php-version). |

## Using the Rector Check workflow

In a consumer project, copy [`examples/caller-rector-check.yml`](examples/caller-rector-check.yml) to
`.github/workflows/rector.yml`.

The project just needs its own Rector setup — `rector/rector` **2** in `require-dev`,
plus a `rector.php`. The workflow runs `composer install` and
`vendor/bin/rector process --dry-run` for you (check-only: it fails when Rector would
change something, and prints the diff of each file in the job log). Apply the changes
locally with `vendor/bin/rector`.

Rector's cache is kept between runs, so a run only re-parses the files that changed.
The workflow caches the directory Rector uses when `rector.php` says nothing
(`/tmp/rector_cached_files`). If `rector.php` calls
`withCache(cacheDirectory: ...)`, pass the same path as `cache-directory` (a relative
path is taken from `working-directory`), or the cache is never saved.

The cache only works from Rector **2.6.3**. Earlier releases detect CI and cache in
memory, so nothing reaches the directory and every run parses every file: the check
still passes or fails correctly, it is just slower. Before 2.6.0 a project can opt back
in with `withCache(cacheClass: FileCacheStorage::class)`; 2.6.0–2.6.2 cannot.

### Inputs

| Input | Default | Description |
| --- | --- | --- |
| `working-directory` | `.` | Directory to check (contains `composer.json` / lockfile). |
| `php-version` | empty | Fallback PHP version, used when `composer.json` declares none; empty for the workflows' own (see [PHP version](#php-version)). The declared PHP version wins (`config.platform.php`, else the newest branch `require.php` allows), and nothing runs below the [PHP floor](#php-version). |
| `cache-directory` | `/tmp/rector_cached_files` | Rector's cache directory (relative to `working-directory`). Set it only when `rector.php` sets its own with `withCache()`. |

## Using the PHPStan workflow

In a consumer project, copy [`examples/caller-phpstan.yml`](examples/caller-phpstan.yml) to
`.github/workflows/phpstan.yml`.

The project just needs its own PHPStan setup — `phpstan/phpstan` (or `larastan`)
in `require-dev`, plus a `phpstan.neon`. The workflow runs `composer install` and
`vendor/bin/phpstan analyse` for you.

### Inputs

| Input | Default | Description |
| --- | --- | --- |
| `working-directory` | `.` | Directory to analyse (contains `composer.json` / `composer.lock`). |
| `php-version` | empty | Fallback PHP version, used when `composer.json` declares none; empty for the workflows' own (see [PHP version](#php-version)). The declared PHP version wins (`config.platform.php`, else the newest branch `require.php` allows), and nothing runs below the [PHP floor](#php-version). |

## Using the Composer Audit workflow

In a consumer project, copy [`examples/caller-composer-audit.yml`](examples/caller-composer-audit.yml) to
`.github/workflows/audit.yml`.

It needs only a `composer.json`. The workflow runs `composer install` and
`composer audit`, which fails on a known security advisory or an abandoned package;
`config.audit` in `composer.json` changes what counts. The caller has no path filter:
an advisory can appear while the dependencies stay the same.

### Inputs

| Input | Default | Description |
| --- | --- | --- |
| `working-directory` | `.` | Directory to audit (contains `composer.json` / `composer.lock`). |
| `php-version` | empty | Fallback PHP version, used when `composer.json` declares none; empty for the workflows' own (see [PHP version](#php-version)). The declared PHP version wins (`config.platform.php`, else the newest branch `require.php` allows), and nothing runs below the [PHP floor](#php-version). |

## Using the Vite Build workflow

In a consumer project, copy [`examples/caller-vite-build.yml`](examples/caller-vite-build.yml) to
`.github/workflows/build.yml`.

The project just needs its own Vite setup — `vite` in `devDependencies`, plus a
`build` npm script. The workflow runs `npm ci`, `npm run build` and then
`npm run types:check` for you, so broken builds surface in CI instead of at
deploy time.

If the project is a Laravel app (an `artisan` file is present), PHP and Composer
dependencies are installed first — and a `.env` with a generated `APP_KEY` is
created from `.env.example` when the project has none — so Vite plugins that
shell out to artisan (e.g. Wayfinder's `wayfinder:generate`) work during the
build. The type check runs *after* the build so such generated code already
exists.

### Inputs

| Input               | Default       | Description                                                                                                      |
| ------------------- | ------------- | ---------------------------------------------------------------------------------------------------------------- |
| `working-directory` | `.`           | Directory to build (contains `package.json` / lockfile).                                                         |
| `node-version`      | empty        | Fallback Node version, used only when the project declares none; empty for the workflows' own (see [Node version](#node-version)). |
| `php-version` | empty | Fallback PHP version for Laravel projects, used when `composer.json` declares none; empty for the workflows' own (see [PHP version](#php-version)). The declared PHP version wins (`config.platform.php`, else the newest branch `require.php` allows), and nothing runs below the [PHP floor](#php-version). |
| `build-script`      | `build`       | npm script that runs the production build.                                                                       |
| `type-check-script` | `types:check` | npm script that runs the TypeScript type check. Pass an empty string to skip it.                                 |

## Using the Pest Browser workflow

In a consumer project, copy [`examples/caller-pest-browser.yml`](examples/caller-pest-browser.yml) to
`.github/workflows/browser.yml`.

The project just needs its own Pest v4 or v5 browser setup —
`pestphp/pest-plugin-browser` (4.x or 5.x, matching Pest) in `require-dev`, `playwright` in
`devDependencies`, and tests in `tests/Browser`. The workflow installs Composer
and npm deps, creates a `.env` with a generated `APP_KEY` (from `.env.example`,
when the project has no `.env`), builds the Vite assets (real JS — browser tests
must not mock Vite), installs Chromium via Playwright and runs
`vendor/bin/pest tests/Browser --parallel`.

Chromium is the only browser installed (Pest's default; keeps the job fast).
Run other browsers locally with `vendor/bin/pest tests/Browser --browser firefox`.

> **Known issue: keep `playwright` below 1.66.** Playwright 1.66.0 stops its
> server when the server's input closes, and `pestphp/pest-plugin-browser` (4.3.1
> and 5.3.0 included) starts it that way, so every browser test fails with
> `Connection to '127.0.0.1:…' failed` (or "is not running or has stopped
> unexpectedly" without `--parallel`). Until the plugin ships the fix
> ([pestphp/pest-plugin-browser#350](https://github.com/pestphp/pest-plugin-browser/pull/350)),
> pin it in `package.json`, for example `"playwright": "~1.65.2"`.

The checks show up as `<your job> / Pest Browser / Run Pest Browser Tests` and
`<your job> / Pest Browser / Resolve test database` (before 2.3.0 they had no
`Pest Browser` level): if a branch protection rule requires them, require these
names.

### Inputs

| Input               | Default        | Description                                                                                                      |
| ------------------- | -------------- | ---------------------------------------------------------------------------------------------------------------- |
| `working-directory` | `.`            | Directory to test (contains `composer.json` / `package.json`).                                                   |
| `php-version` | empty | Fallback PHP version, used when `composer.json` declares none; empty for the workflows' own (see [PHP version](#php-version)). The declared PHP version wins (`config.platform.php`, else the newest branch `require.php` allows), and nothing runs below the [PHP floor](#php-version). |
| `node-version`      | empty         | Fallback Node version, used only when the project declares none; empty for the workflows' own (see [Node version](#node-version)). |
| `database`          | `none`         | `mariadb`, `mysql` or `postgres` to start that service with a `testing` database (see [Test database](#test-database)). |
| `database-version`  | (empty)        | Image tag of the database; empty for the engine's default.                                                       |
| `suite-path`        | `tests/Browser`| Path of the browser test suite passed to Pest.                                                                   |

## Using the GitHub Release workflow

In a consumer project, copy [`examples/caller-github-release.yml`](examples/caller-github-release.yml) to
`.github/workflows/release.yml`.

The project just needs a `CHANGELOG.md` with a section for the tag. The workflow
extracts that section and opens the Release with it as the body, so the two can
never drift apart. **A tag whose version has no section fails the job** rather
than publishing a release with no notes.

Both heading conventions are accepted — `## [1.2.3] - 2026-07-25` and
`## v1.2.3 - 2026-07-25`, with or without the date. The version is matched
exactly, so `v1.2.3` never picks up `## [1.2.30]`, and a tag with build metadata
(`v1.0.0+build.5`) finds its own section. A `## ` line inside a fenced code
block is not a heading, a changelog with Windows line endings works, and the
version links that close a Keep a Changelog file (`[1.2.3]: https://...`) are
left out of the notes. **A section with no content fails the job** too. A tag carrying a suffix
(`v1.0.0-beta.1`) is marked as a prerelease; anything else becomes the latest
release. Re-running on a tag that already has a Release updates it in place, so
the `workflow_dispatch` retry is safe.

The check shows up as `<your job> / Create GitHub Release` (before 2.4.3,
`<your job> / release`).

Two things the caller owns:

- **`permissions: contents: write`.** A reusable workflow inherits the caller's
  permissions and cannot widen them; without this the job cannot create a release.
- **`v*.*.*`, not `v*`.** A repository that also publishes a moving major tag
  (`v1`) must not try to release it — it has no CHANGELOG section, so the job
  would fail on every release.

### Inputs

| Input | Default | Description |
| --- | --- | --- |
| `tag` | `""` | Tag to release. Empty means the ref that triggered the caller. |
| `changelog` | `CHANGELOG.md` | Path to the changelog the notes are read from. |
| `working-directory` | `.` | Directory to operate in (contains the changelog). |

## License

[MIT](LICENSE) © Scrapkit
