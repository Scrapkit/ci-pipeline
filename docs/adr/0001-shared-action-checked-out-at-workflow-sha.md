# Shared action checked out at the workflow's own commit

The six workflows that set up PHP had four copies of the PHP version logic, and they
had drifted apart. That logic now lives once, in `.github/actions/setup-php-project`
(named `resolve-php` until it took over the rest of PHP project setup). Each
workflow checks out `ci-pipeline` at `job.workflow_sha`, the commit the reusable
workflow itself runs from, into `.ci-pipeline`, and calls the action from there. It
does not reference the action as `Scrapkit/ci-pipeline/.github/actions/setup-php-project@v2`.
A step's `uses:` cannot hold an expression, so a fixed ref would pair a consumer's
pinned workflow (say `@v2.0.0`) with whatever the moving `v2` tag points to that day.

## Considered Options

- **Reference the action at the moving major tag (`@v2`).** Simplest, but a workflow
  and its action can come from different releases.
- **Reference the action at the exact tag (`@v2.0.0`), bumped every release.** It is
  easy to forget the bump, and the commit refers to a tag that does not exist yet.
- **Keep a copy of the logic in every workflow, with a test that keeps the copies
  identical.** No extra checkout, but the duplication is the problem this replaces.

## Consequences

- Every workflow that sets up PHP needs two extra steps: checking out `ci-pipeline`
  before it resolves the version, and removing that checkout afterwards. The checkout
  takes only `.github/actions/` (non-cone sparse checkout, so no top-level files
  either) and lasts a few seconds; for private consumer projects GitHub rounds every
  job up to the minute.
- It relies on the `job.workflow_repository` and `job.workflow_sha` contexts, which do
  not exist on GitHub Enterprise Server, and on `ci-pipeline` being public, so the
  checkout needs no token. Making the repository private means granting consumers
  read access to it.
- `.ci-pipeline` has to sit inside the consumer's workspace (`actions/checkout` only
  writes there), so it is removed right after PHP project setup. Left in place,
  tools that scan the whole workspace would read it: Tailwind v4 would build classes
  from its files during Vite Build and Pest Browser.
- The action cannot use an action with a post step (such as `actions/cache`):
  the runner runs post steps at the end of the job from the action's directory,
  which is gone by then, and the job fails. It restores and saves the Composer
  cache as two separate steps instead.
- `tests/workflows.sh`, run by `self-test.yml`, fails if a workflow that sets up PHP
  stops using the action this way.
