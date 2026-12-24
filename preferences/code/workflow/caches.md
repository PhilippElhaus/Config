# Caches

- Group generated tool caches under one ignored repository directory,
  such as `.cache/`. Give each tool a subdirectory. Keep installed
  dependencies, release artifacts, and backups in their own locations.
- Reuse dependency downloads and build results with matching lockfiles,
  inputs, configuration, and tool versions. Keep shared package caches
  in their normal tool-managed locations.

## Shared inputs

Share only immutable, digest-verified downloads inside one trust boundary.
Bind each object to the source, platform, toolchain and lockfile. Give a
trusted writer exclusive staging and atomic publication. Give jobs read-only
access and private scratch space. Separate writers from untrusted changes.
Keep compiler targets, profiles and working files local to the job.

Set a quota and a minimum free-space reserve. Evict only inactive, owned
objects. Reject a missing volume, link, partial write or digest mismatch.
On a miss, use the normal verified download or fail safely. Never treat a
cache hit as evidence of a test result. Compare cold and warm runs with
copy time, queue time and bytes sent and received before expanding use.
