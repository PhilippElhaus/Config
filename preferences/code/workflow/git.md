# Git

- Keep `main` as the single long-lived branch. Start from updated
  `main` and keep feature branches small and short-lived.
- Keep the canonical checkout on `main` by default. Prefer a separate
  worktree for feature branches. If you use the canonical checkout for a
  feature, return it to `main` and sync it with `origin/main` as soon as
  the work is pushed and ready for review.
- Keep the canonical checkout in place. Put extra worktrees under the
  repository's ignored `.worktrees/<task>/` directory by default. Check
  for an existing task worktree before creating one and preserve
  unrelated work.
- After the pull request merges, fetch from `origin`, fast-forward local
  `main`, and verify that both point to the same commit. Preserve
  uncommitted changes and local-only commits. If they prevent the switch
  or sync, report what remains.
- After a branch is merged, remove the merged branch and prune stale
  remote-tracking refs. Preserve unique work.

## Commit scope

Give each commit one clear purpose. Keep the implementation together with
the tests and documentation that explain or verify it. Put unrelated
changes in separate commits.

A focused feature or fix can be one commit. For larger work, split where
a reviewer can understand, verify, or revert a meaningful part on its
own. Each commit should leave the project in a working state. File count,
diff size, and the number of implementation steps are poor reasons on
their own to split a change.

## Commit messages

- Use [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/#summary).
  Write `type: short description`. Add a scope when it clarifies the change,
  as in `fix(parser): handle empty input`.
- Use `feat` for a new feature and `fix` for a bug fix. For other changes,
  use a fitting type such as `docs`, `refactor`, `test`, `build`, or `ci`.
- Mark a breaking change with `!` before the colon, as in
  `feat(api)!: remove the legacy endpoint`, or describe it in a
  `BREAKING CHANGE: <description>` footer. Either form works with any type.
- Add a body or footers when useful. Leave a blank line before each section.
