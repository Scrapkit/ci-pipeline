# ci-pipeline

Reusable **GitHub Actions** workflows for Scrapkit projects (Laravel + React/Inertia +
TypeScript). Centralizing CI here keeps every project's pipeline consistent and updated
from one place. Each project keeps its own tooling config (ESLint, Prettier, …); these
workflows just *run* it.

## Workflows

| Workflow | File | Description |
| --- | --- | --- |
| JS ESLint | [`.github/workflows/js-eslint.yml`](.github/workflows/js-eslint.yml) | Installs deps and runs ESLint against a JS/TS project (`workflow_call`). |

## Using the ESLint workflow

In a consumer project, add `.github/workflows/lint.yml` (see
[`examples/caller-eslint.yml`](examples/caller-eslint.yml)):

```yaml
name: Lint

on:
  pull_request:
    paths: ["**/*.{js,jsx,ts,tsx}", "package.json", "package-lock.json"]

jobs:
  eslint:
    uses: Scrapkit/ci-pipeline/.github/workflows/js-eslint.yml@main
    with:
      max-warnings: "0"
```

The project just needs its own ESLint setup — `eslint` and its config/plugins in
`devDependencies`, plus an `eslint.config.js`. The workflow runs `npm ci` and
`npx eslint .` for you.

### Inputs

| Input | Default | Description |
| --- | --- | --- |
| `working-directory` | `.` | Directory to lint (contains `package.json` / lockfile). |
| `node-version` | `22` | Fallback Node version. Auto-detected from `.nvmrc` / `.node-version` / `package.json#engines.node` when present. |
| `max-warnings` | `0` | Max ESLint warnings allowed before the job fails. |

## License

[MIT](LICENSE) © Scrapkit
