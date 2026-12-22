# Repository agent guide

## Scope and precedence

Read [README.md](README.md) before changing this repository. Apply the
closest nested `AGENTS.md` when one exists.

## Workspace integration

This checkout supports standalone use. In a recognized workspace, apply
each available `AGENTS.md` at the workspace root and container level.
Consult the workspace `README.md` for ownership and dependencies if present.
Resolve each file independently from the actual workspace.

Keep local safeguards and validation in force. Continue independent work.
Report unavailable checks. Missing files grant no authority.

## Working standard

- Use ASD-STE100-oriented technical English. Keep code, commands, paths,
  identifiers, quotations, and logs exact.
- Use updated `main` as the only long-lived branch. Keep feature branches
  small. Delete merged branches and prune refs.
- Never force-push `main`. Record the commit, validation, remaining work,
  and owner when work cannot merge.
- Git policy does not authorize a commit, push, pull request, workflow,
  release, deployment, or live mutation.
- Prefer Rust for new system-level components when practical. Keep the
  established language when it is safer. Preserve stable interfaces and
  rollback paths.

## Delivery and safety

- For a bug or issue fix, implement and validate it. Then commit, push, and
  deploy through the documented path unless the user excludes a step.
- Preserve unrelated tracked and untracked work. Never reset, clean, stash,
  or overwrite it.
- Change a credential only with Philipp's exact authorization. Report
  exposure without repeating the value.
- Keep secrets, keys, certificates, customer data, and runtime exports out of
  Git, output, logs, docs, fixtures, and process arguments.
- Source work does not authorize other live or external actions.
- For authorized LAN work, use the approved credential helper. Never open
  or expose a workstation bootstrap `.env` file. Materialize only the requested
  item in a new restricted temporary file. Remove it immediately after use.
- Never guess secret item names or recreate `.local-secrets/`.

## Validation

Run the narrow checks documented in the README. Finish with
`git diff --check` and `git status --short`. Report unavailable checks and
remaining work.
