# ci-pipeline

Reusable GitHub Actions workflows that Scrapkit projects call to run their CI the same
way everywhere.

## Language

**Consumer project**:
A Scrapkit repository that calls one of these workflows and owns the tool's config and
dependencies.
_Avoid_: client, caller repo, downstream

**Check workflow**:
A workflow that runs a tool able to fix code, only in verify mode: it fails if the tool
would change something and never writes to the consumer project (Pint Check, Prettier
Check, Rector Check).
_Avoid_: lint workflow, fixer workflow
