# Pipelines

- Keep GitHub Actions YAML short. Put substantial shell logic in
  versioned, testable helpers. Use named flags to make inputs explicit.
- Use forward slashes in workflow path literals so the same workflow can
  address files on Windows and Linux runners.
- Keep dependencies on supported versions. Verify upgrades and preserve
  required checks when simplifying a pipeline.

## Runner selection

- Keep personal repositories and untrusted changes on isolated hosted
  runners. Use an approved private runner for trusted organization work
  only when the repository, event, ref, platform and available capacity
  qualify. Keep each organization's access separate.
- Select the runner before the job enters the queue. If eligibility or
  capacity is unknown, use a hosted runner for equivalent checks. Hold
  work that needs an unavailable device, identity or protected environment.
- Keep independent check names, permissions and native platforms. Run
  the complete suite on main unless a project passes the
  [qualification checks](../../testing/workflow/selection.md#qualified-main-pushes).
  Keep release and publication gates separate.
  Never repeat a publication to recover a delayed validation job.
- Compare queue time, setup, transfers and execution. Keep compiler output
  and coverage build directories off the WAN. Reuse verified downloads
  within a trust boundary. A cache miss must permit a clean build.
- Give each equivalent build or test one owner per platform. Check the
  source, toolchain, flags, features and target before removing a duplicate.
  Verify that a failure still blocks the workflow.

## Capacity and recovery

- Check eligibility per job. A free slot is an observation. A second
  concurrent job needs a second free slot or an independent fallback.
  Keep selector and recovery references pinned to the same reviewed revision.
- Preserve user cancellations, failures, active jobs and completed work. Before
  one hosted retry, verify a sustained unassigned stall, the complete
  job list, attempt, cancellation owner and original revision. Stop on
  uncertainty. Never replay a release, deployment or other side effect.
- Apply the [cache rules](caches.md) and measure [optional lab work](labs.md)
  before routing more work off the default path.

## Local documentation

Link the CI guide from the repository README. Describe triggers, runner
eligibility, fallback, mandatory checks and how to run the full suite.
Explain any reuse, invalidation, optional services and recovery. Include
the commands, result location and rollback steps. Keep the guide usable
without this workspace. Keep private details out of public repositories.

## New repositories

Include a GitHub Actions workflow in the first commit of each new GitHub
repository. If no check is ready, use `.github/workflows/placeholder.yml`.

```yaml
name: Placeholder

on:
  workflow_dispatch:

permissions: {}

jobs:
  placeholder:
    # GitHub skips this job before it assigns a runner.
    if: ${{ !always() }}
    runs-on: ubuntu-latest
    steps:
      - run: "true"
```

Only a manual request can start this workflow. The job condition is always
false. An unavailable runner cannot cause a queue or a failure notification.
Keep this placeholder out of required checks. Replace it when the first
real workflow is ready.
