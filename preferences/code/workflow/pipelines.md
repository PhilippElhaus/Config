# Pipelines

- Keep GitHub Actions YAML short. Put substantial shell logic in
  versioned, testable helpers. Use named flags to make inputs explicit.
- Use forward slashes in workflow path literals so the same workflow can
  address files on Windows and Linux runners.
- Keep dependencies on supported versions. Verify upgrades and preserve
  required checks when simplifying a pipeline.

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
