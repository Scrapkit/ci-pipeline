# ci-pipeline

Reusable GitHub Actions workflows that Scrapkit projects call to run their CI the same
way everywhere.

## Language

**Consumer project**:
A Scrapkit repository that calls one of these workflows and owns the tool's config and
dependencies.
_Avoid_: client, caller repo, downstream

**Laravel app**:
A consumer project with an `artisan` file in its working directory; nothing else
(`composer.json`, `laravel/framework`) is looked at. The workflows give it what booting
the app needs: its Laravel environment, and PHP for Vite Build.
_Avoid_: Laravel project (when it means the detection), framework detection

**Check workflow**:
A workflow that runs a tool able to fix code, only in verify mode: it fails if the tool
would change something and never writes to the consumer project (Pint Check, Prettier
Check, Rector Check).
_Avoid_: lint workflow, fixer workflow

## PHP version

**Declared PHP version**:
The PHP version a consumer project asks for in `composer.json`: the platform PHP if
set, else the lowest version of the newest branch its constraint allows.
_Avoid_: required version, target version

**PHP floor**:
The oldest PHP branch any workflow runs on; a declared PHP version below it is raised
to it. It moves only with a major release of the workflows.
_Avoid_: minimum version, min PHP

**Fallback PHP version**:
The PHP version a workflow runs on when the consumer project declares none: the
workflows' own, kept in one place and bumped by hand with a release, unless the consumer
project picks another through the `php-version` input.
_Avoid_: default PHP

**PHP project setup**:
Getting a consumer project ready to run a PHP tool: PHP at the version it resolves to,
with the project's Composer dependencies installed and, for a tool that boots the app,
its Laravel environment.
_Avoid_: PHP install, environment setup

**Laravel environment**:
The `.env` with a generated `APP_KEY` that a Laravel app gets from its `.env.example`
when it has no `.env`, so the app boots on the runner.
_Avoid_: env file setup, dotenv

## Node version

**Declared Node version**:
The Node version a consumer project asks for: in the first of `.nvmrc`, `.node-version`
and `package.json` (`volta.node`, the `node` entry of `devEngines.runtime`,
`engines.node`, `volta.extends`). It may be a range or an alias; `actions/setup-node`
turns it into a version.
_Avoid_: required version, engines version

**Fallback Node version**:
The Node version a workflow runs on when the consumer project declares none: the
workflows' own (the current LTS), kept in one place and bumped by hand with a release,
unless the consumer project picks another through the `node-version` input.
_Avoid_: default Node

**Node project setup**:
Getting a consumer project ready to run a Node tool: Node at the version it resolves to,
with the project's npm dependencies installed (`npm ci`).
_Avoid_: Node install, npm setup

## Test database

**Test database**:
The database service a Pest job runs next to, chosen by the `database` input (none,
mariadb, mysql or postgres): a `testing` database on 127.0.0.1, at the engine's
standard port, with no password, and the `DB_*` variables that point the tests at it.
_Avoid_: DB service, test DB container

**Default database version**:
The image tag a test database runs on when the consumer project gives no
`database-version`: one per engine, bumped by hand with a release. Written
out only in `test-database.sh` and the README's Test database table.
_Avoid_: latest, fallback database
