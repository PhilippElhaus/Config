# Selection

## Projects

- Prefer Nx for test impact analysis (TIA) where the repository fits it.
  Use `nx affected` to find affected projects and downstream consumers.
  Keep independent repositories separate.

## Tests

- Use Nx to coordinate a second stage inside each affected project.
  Select tests down to individual functions or cases where reliable
  dependency or coverage data supports that granularity.
- Use the runner's change-aware selection where it fits. Examples
  include Vitest's related test-file selection and compatible Python
  rstest selection. Use verified dependency or per-test coverage maps
  for Rust and Bash where available.
- Account for shared fixtures, helpers, generated inputs, and dynamic
  dependencies. Verify support in the installed runner before narrowing
  a test run.
- Check selection with representative source changes. Show which
  projects and tests ran, which were skipped, and why.

## Fallback

- Use both levels for pull requests when reliable. Run the full relevant
  suite when the graph or change base is incomplete, stale, or uncertain.
- Reuse cached results only when source, dependencies, configuration, and
  tool versions match. Use a bounded Git history fetch when it gives a
  reliable change base.
- Run the complete suite on `main` by default. Preserve contract, release,
  and platform checks. Use scheduled regression and coverage runs when
  they add useful assurance.

## Qualified main pushes

Keep full testing as the default. Qualify each selector separately
on each supported platform. Limit selection to ordinary trusted main
pushes after local policy, tests and downstream consumers agree. This exception enables no repository
by itself.

1. Compare at least ten representative changes, negative fixtures and a
   matching live full run. Require zero missed relevant failures and a
   measured saving after planning and map collection.
2. Resolve the pushed revision. Compare it with the latest trusted,
   successful full ancestor with the same suite and compatible toolchain. Include changes after failed, cancelled and
   selected runs, deletions and both sides of renames. Run full if history,
   ownership, graph, platform or evidence is incomplete.
3. Include new tests, changed tests and transitive consumers. Run each
   uncertain suite in full. An empty selection needs an explicit rule
   proving unchanged mandatory inputs and no impact. Otherwise run full.
   Keep mandatory checks and their result names.
4. Bind versioned evidence to repository, workflow, suite, event, revisions,
   run, attempt, time, mode, reason, tools, inputs and any map digest.
   Record required, executed and omitted IDs. Verify final success and
   every required job independently before trusting provisional results.
5. Keep manual and recovery full runs. Preserve release, deployment and
   owner freshness rules, including exact-revision push requirements.
   Selected runs never refresh full evidence. Run full when regression
   evidence is overdue. At the first miss, stop narrowing, quarantine
   the affected map and run the complete suite at that revision.
