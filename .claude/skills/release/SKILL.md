---
name: release
description: Cut a ci-pipeline release from the changelog's Unreleased section, publish it, and move the major tag.
argument-hint: "[X.Y.Z]"
disable-model-invocation: true
---

# Release ci-pipeline

Requested version: `$ARGUMENTS` (empty: propose one in step 2).

Consumer projects pin the major tag (`@v2`), so moving it changes what all of
them run at once. Publishing and moving the tag are two separate decisions: ask
for each one at its gate, even if the user asked for "a release".

Below, `X.Y.Z` is the version and `vX` its major tag. Stop and report at the
first check that fails; never work around it.

## 1. Check that main can be released

```bash
git status --porcelain            # must print nothing
git switch main && git pull --ff-only
git log origin/main..main --oneline   # must print nothing
gh pr list                        # tell the user about any open PR
```

The self-test must be green for the code being released. It only runs when
`.github/`, `tests/` or `examples/` change, so the last run may be on an earlier
commit:

```bash
gh run list --workflow self-test.yml --branch main --event push -L 1 \
  --json headSha,status,conclusion,url
git diff --stat <headSha> HEAD -- .github tests examples   # must print nothing
```

## 2. Settle the version

Read `## [Unreleased]` in `CHANGELOG.md`, and compare it with what was merged
since the last release:

```bash
gh release view --json tagName --jq .tagName
git log <last tag>..HEAD --first-parent --oneline
```

- No Unreleased section, or an empty one: there is nothing to release. Stop, and
  list the merged changes that have no entry. Changes internal to this
  repository need none; if one affects consumers, its entry is missing.
- Version, by what consumers see: breaking is major, a new workflow, input or
  check name is minor, the rest is patch. If the requested version disagrees,
  say so.
- The version must be higher than the last release, and its tag must not exist:
  `git ls-remote --tags origin vX.Y.Z` prints nothing.
- A new major also needs the `@vX` references in the README and the examples
  updated, in a PR merged before the release.

## 3. Gate: publish

Show the version and why, the changelog section, and any open PR. Ask whether to
publish `vX.Y.Z`, and wait for the answer.

## 4. Publish

Rename `## [Unreleased]` to `## [X.Y.Z] - YYYY-MM-DD` (today). That is the whole
commit. Check that the notes can be extracted before anything is pushed:

```bash
.github/actions/changelog-notes/changelog-notes.sh vX.Y.Z CHANGELOG.md
git diff --stat                   # CHANGELOG.md only, one line changed
git commit -m "docs: cut X.Y.Z" CHANGELOG.md
git tag -a vX.Y.Z -m "vX.Y.Z"
git push --atomic origin main vX.Y.Z
```

`--atomic`: if main has moved, the tag is not pushed either. In that case stop
and tell the user: the commit and the tag exist only locally, and have to be
undone before starting again from step 1.

The tag starts `release.yml`, which opens the GitHub Release. The run takes a
few seconds to show up:

```bash
gh run list --workflow release.yml --branch vX.Y.Z -L 1 --json databaseId,status
gh run watch <databaseId> --exit-status
gh release view vX.Y.Z --json url,isDraft,isPrerelease
```

If the run fails, leave the tag where it is and do not go on to step 5.
`release.yml` can be rerun on the tag by hand; its comments say how.

## 5. Gate: move the major tag

Read the tag from the remote. The local one may be stale: `git fetch` does not
update a tag that already exists.

```bash
git ls-remote --tags origin 'vX' 'vX^{}'   # the ^{} line, if any, is the commit
```

Write that commit down as `<previous>`. Show the user the release link, the
move (`<previous>` to `vX.Y.Z`) and the rollback command below. Ask whether to
move `vX`, and wait for the answer. If it is no, the release is complete and
`vX` stays; say so.

## 6. Move it

```bash
git tag -fa vX -m "vX (major moving tag)" 'vX.Y.Z^{commit}'
git push --force origin refs/tags/vX
git ls-remote --tags origin 'vX^{}' 'vX.Y.Z^{}'   # both on the same commit
```

Force the push of this one tag only. Never delete it to recreate it: in between,
`@vX` resolves to nothing and every consumer's CI fails.

Rollback, only if the user asks:

```bash
git tag -fa vX -m "vX (major moving tag)" <previous>
git push --force origin refs/tags/vX
```

## 7. Report

The release link, the commit `vX` is on, the rollback command with the real
commit in it, and anything left open.
