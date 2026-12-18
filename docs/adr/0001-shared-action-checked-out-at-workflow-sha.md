# Shared action checked out at the workflow's own commit

The six workflows that set up PHP had four copies of the PHP version logic, and they
had drifted apart. That logic now lives once, in `.github/actions/setup-php-project`
(named `resolve-php` until it took over the rest of PHP project setup). Each
workflow checks out `ci-pipeline` at `job.workflow_sha`, the commit the reusable
workflow itself runs from, into `.ci-pipeline`, and calls the action from there. It
does not reference the action as `Scrapkit/ci-pipeline/.github/actions/setup-php-project@v2`.
A step's `uses:` cannot hold an expression, so a fixed ref would pair a consumer's
pinned workflow (say `@v2.0.0`) with whatever the moving `v2` tag points to that day.

The six workflows that run on Node had the same problem with the Node version: six
inline copies, one of which (Prettier Check) had drifted. Node project setup (the
version, `actions/setup-node` with its npm cache, `npm ci`) lives in
`.github/actions/setup-node-project`, checked out the same way. Until 2.2.3 only the
version source lived there (as `resolve-node`), and each workflow ran `setup-node` and
`npm ci` itself: see "Remove the checkout after use" below.

`actions/checkout` only writes inside the consumer's workspace, so the checkout lands
in `.ci-pipeline` there, and the next step moves it to `$RUNNER_TEMP/ci-pipeline`,
outside it. The workflows use the actions from there, as
`./../../_temp/ci-pipeline/.github/actions/…`: a local `uses:` path starts at the
workspace, may climb out of it with `..`, and cannot hold an expression such as
`${{ runner.temp }}`.

The GitHub Release workflow took its release notes from the changelog with inline
awk, untested. That extraction lives in `.github/actions/changelog-notes`, checked
out the same way, with its cases in `tests/changelog-notes`.

Pest and Pest Browser each carried the same database service and a second copy of
the test step with the `DB_*` variables. A job's `services:` can't come from a
composite action, so `.github/actions/test-database` only describes the test
database (image, ports, health check, the service's environment, the `DB_*`
variables): each workflow runs it, checked out the same way, in a job of its own,
and the test job builds its one service from that job's outputs.

Since 2.3.0 Pest and Pest Browser keep those two jobs once, in the internal
`_pest.yml`, which both call as `./.github/workflows/_pest.yml`. In a called
workflow, a local `uses:` resolves at that workflow's own commit, not the
consumer's, and `job.workflow_sha` in the nested jobs is `_pest.yml`'s commit
in `ci-pipeline` (checked with a spike before the change), so the checkout above
works there unchanged.

Since 2.4.0 the PHP tools (PHPStan, Pint Check) and the Node tools (ESLint,
Prettier Check, Vitest, Playwright) do the same through `_php-tool.yml` and
`_node-tool.yml`: one job that checks `ci-pipeline` out, moves it, sets the
project up and runs the command its public workflow hands over. The checkout
and move steps went from thirteen copies to six.

## Considered Options

- **Reference the action at the moving major tag (`@v2`).** Simplest, but a workflow
  and its action can come from different releases.
- **Reference the action at the exact tag (`@v2.0.0`), bumped every release.** It is
  easy to forget the bump, and the commit refers to a tag that does not exist yet.
- **Keep a copy of the logic in every workflow, with a test that keeps the copies
  identical.** No extra checkout, but the duplication is the problem this replaces.
- **Remove the checkout after use** (the layout until 2.2.3). `.ci-pipeline` stayed
  in the workspace and each workflow removed it right after its last shared action,
  before any tool scanned the workspace. But the runner runs an action's post steps
  at the end of the job, from the action's directory, which was gone by then: the
  shared actions could not use an action with a post step, such as
  `actions/setup-node` or `actions/cache`, so Node setup stayed in every workflow,
  the Composer cache took two steps, and every workflow had to keep the removal in
  the right place.

## Consequences

- Every workflow that uses a shared action needs two extra steps: checking out
  `ci-pipeline` and moving it out of the workspace. The checkout takes only
  `.github/actions/` (non-cone sparse checkout, so no top-level files either) and
  lasts a few seconds; for private consumer projects GitHub rounds every job up to
  the minute.
- It relies on the `job.workflow_repository` and `job.workflow_sha` contexts, which do
  not exist on GitHub Enterprise Server, and on `ci-pipeline` being public, so the
  checkout needs no token. Making the repository private means granting consumers
  read access to it.
- It relies on the GitHub-hosted runner layout, where `RUNNER_TEMP` is
  `$GITHUB_WORKSPACE/../../_temp`: the `uses:` path is written out, since it cannot
  be an expression. The move step checks it and fails with an error that says so; a
  self-hosted runner or a container job laid out otherwise is not supported.
- Out of the workspace, the actions are never read by tools that scan the whole
  workspace (Tailwind v4 would build classes from their files during Vite Build and
  Pest Browser), and they are still there when their post steps run at the end of
  the job: the actions may use actions with post steps. `setup-node-project` runs
  `actions/setup-node`, and `setup-php-project` caches Composer packages with
  `actions/cache`; both caches are saved at the end of a successful job.
- Workflows that only run on Node (ESLint, Prettier Check, Vitest, Playwright) pay
  for the checkout too, to set Node up.
- The GitHub Release workflow checks `ci-pipeline` out after the consumer project's
  code, which would otherwise wipe it, and runs with no default working directory, so
  that moving `.ci-pipeline` happens at the workspace root.
- The test database costs Pest and Pest Browser a job of its own, a few seconds
  long, even with no database (it also checks the inputs); for private consumer
  projects GitHub bills it as a minute. The service's port list goes through
  `fromJSON`, because GitHub rejects an empty port entry even for a service it
  skips. The self-test runs `pest.yml` on a fixture project with each engine,
  and with none, so `_pest.yml`'s database job and service are tested where
  they are, not through a copy.
- `tests/workflows.sh`, run by `self-test.yml`, fails if a workflow that sets up PHP
  or Node, or the GitHub Release workflow, stops using its action this way, if its
  checkout and move steps differ from the shared ones, if it removes `.ci-pipeline`
  or uses an action from it, if a Node workflow sets Node up or installs npm
  packages itself, or if the test database workflow (`_pest.yml`) stops
  describing its database through the shared action or building its service
  from that job's outputs, or if a public workflow that calls an internal one
  (`_*.yml`) runs steps or sets something up itself, or leaves one of its
  inputs unused.
