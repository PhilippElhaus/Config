# GitHub Org Runner Reconciliation (Windows + WSL)

Automated, idempotent boot-time reconciliation for org-level self-hosted runners in `elhaus-labs`.

## Environment

- Windows runners:
  - `NUC-WIN-1` on `D:\`
  - `NUC-WIN-2` on `E:\`
- WSL runners (Ubuntu-24.04):
  - `NUC-LINUX-3` on `/mnt/f`
  - `NUC-LINUX-4` on `/mnt/g`
  - `NUC-LINUX-5` on `/mnt/h`

Each runner directory must already exist and contain runner files (`config.cmd` / `config.sh`).

## What The Scripts Do

- `install.ps1` (Windows):
  - Runs as `SYSTEM`
  - Lists org runners
  - If runner exists: ensures it is running
  - If missing: registers in-place (remove/retry if locally configured) and starts it
- `install.sh` (WSL):
  - Same reconciliation logic for Linux runners
  - Auto-loads `GITHUB_PAT` from env, `/etc/profile.d/github_pat.sh`, or `/etc/environment`
  - Keeps the existing listener when it already serves the runner directory
  - Starts the runner with `svc.sh`, with `run.sh` as the fallback

The optional `--ops` mode calls a separately installed `/usr/local/bin/ops_listener.sh`.
It exits before the Labs credential lookup and reconciliation.
The host owner supplies the runner name, mode, and private input.
Do not pass a credential on the command line.
The ordinary Labs command and `--once` still use the existing paths.

## Check the runner dispatch

Keep the Windows and Linux paths listed above independent of Ops storage.
Preserve the existing boot commands and the listener owner when checking
the configuration. Verify the installed script against its source before
replacing it. A storage change does not require a new runner registration.

Run `pwsh -NoProfile -File tests/Test-RunnerDispatch.ps1` from the repository
root. The test checks the Labs paths and confirms that `--ops` dispatch
precedes Labs credential loading. It does not start either installer.

## Required PAT

Fine-grained PAT for org `elhaus-labs` with:

- `Self-hosted runners: Read and write`
- SSO authorization enabled for org (if SAML is enabled)

## Install / Setup

1. Windows script deployment:
   - Copy `install.ps1` to `C:\scripts\ensure-org-runners.ps1`
   - Set machine PAT:
     - `[Environment]::SetEnvironmentVariable("GITHUB_PAT","<PAT>","Machine")`

2. Linux script deployment:
   - Copy `install.sh` to `/usr/local/bin/ensure-org-runners.sh`
   - `chmod +x /usr/local/bin/ensure-org-runners.sh`

3. WSL PAT source (one of these):
   - `/etc/profile.d/github_pat.sh` exporting `GITHUB_PAT`
   - or `/etc/environment` containing `GITHUB_PAT=...`

4. Scheduled tasks:
   - Windows task (On startup, user `SYSTEM`):
     - `powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\scripts\ensure-org-runners.ps1`
   - WSL task (On startup, under the Windows account that owns `Ubuntu-24.04`):
     - Use the owner account even for a noninteractive boot. WSL distributions belong to that account.
     - If the host has a combined launcher, keep it and let it run the command below.
     - `wsl.exe -d Ubuntu-24.04 -- /usr/local/bin/ensure-org-runners.sh`
     - Set the execution time limit to unlimited. The foreground command keeps
       WSL running after reconciliation. Set the multiple-instance policy to
       `IgnoreNew`.
   - To reconcile once from an already running WSL session, pass `--once`.

## Logs

- Windows: `C:\scripts\logs\ensure-org-runners.log`
- WSL runtime log: `/var/log/ensure-org-runners.log` (fallback `/tmp/ensure-org-runners.log`)
- WSL bootstrap trace: `C:\scripts\logs\ensure-org-runners-wsl-bootstrap.log`

If the GitHub runner log reports a session conflict, compare the live listeners
with the runner directories above. Check the systemd unit's working directory
before repairing its service. Let active jobs finish before stopping a listener.

## Quick Verification

- Reboot host
- Confirm logs show script version/startup lines
- Confirm the WSL scheduled task stays `Running` after reconciliation
- Confirm runners are online in org settings
- Reboot again and verify no duplicate runners are created
