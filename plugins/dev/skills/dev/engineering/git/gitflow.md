# gitflow -- Git Flow (Vincent Driessen, 2010)

A leaf of `../git.md` (read it first: the shared rules apply here too).

Source: https://nvie.com/posts/a-successful-git-branching-model/ -- the
author's 2020 note on that page points teams doing continuous delivery to
a simpler flow (`github-flow`).

| Branch | Cut from | Merges into |
|---|---|---|
| `main` | -- | nothing; every merge on it is a release, tagged `vX.Y.Z` |
| `develop` | `main`, once | nothing; the integration branch of the next release |
| `feature/`, `docs/`, `chore/` + `issue-N` | `develop` | `develop` |
| `release/vX.Y.Z` | `develop`, when it holds what the version ships | `main` (+ tag) and `develop` |
| `bug/issue-N`, `hotfix/issue-N` (a fix) | `main` | `main` (+ tag), then `develop`, then the open `release/vX.Y.Z` -- in that order |

- Work lands on `develop`, never on a release branch. A release branch
  takes only the version bump, docs, and fix branches already merged into
  `main` and `develop`.
- A fix never starts from `develop` or from a release branch, and a
  release branch never holds a fix that `main` and `develop` lack.
- Every merge is `--no-ff`, so each branch's commits stay grouped.
- The version bump is a commit on the release or fix branch, before it
  merges into `main`.
- `Closes #N` fires on a merge into `develop` only when `develop` is the
  repo's default branch; otherwise close by hand.
