# Configuration Repository

Versioned shell, editor, public-key, runner, synchronization, and media helpers for Philipp's workstations. This repository does not contain private keys or runtime secrets.

Windows Terminal defaults to PowerShell 7. Its separate PowerShell 5.1 profile
remains available for compatibility. Keep this default when applying the
terminal settings. Do not replace unrelated local profiles or settings.
RAM-disk task definitions prefer the installed absolute PowerShell 7 path.
They use the absolute Windows PowerShell 5.1 path only when PowerShell 7 is
absent. Existing tasks and deployed RAM-disk scripts require a separate,
reviewed action update; running the installer also runs the storage payload.

## Windows temporary storage

Keep the user `TEMP` and `TMP` in the local profile's `AppData\Local\Temp`.
Keep machine defaults at `%SystemRoot%\Temp`. On IMAC18 the ImDisk volume
accepts file writes but fails DOS path resolution with Win32 error 1.
This breaks tools that require a canonical path, including Node and Codex.
Use R: only for explicit scratch storage and caches that work there.

To migrate a previous installation, check the script used by each RAM-disk
task. Remove the old TEMP/TMP writes from each deployed copy before restoring
the four environment values. Preserve host-specific folders. Change only
the previous R: defaults. Notify Windows of the environment change and start
a fresh session. Check `[IO.Path]::GetTempPath()` and run
`node -p "require('fs').realpathSync.native(require('os').tmpdir())"`.
Both checks must resolve to the profile's temp directory.

## Map

| Path | Scope |
| --- | --- |
| `bash/` | Bash and terminal configuration. |
| `caddy/` | Private LAN HTTPS ingress for the imac workstation. |
| `powershell/` | PowerShell profile and terminal settings. |
| [`preferences/`](preferences/README.md) | Code, testing, design, operations, and writing preferences. |
| `Public Keys/` | Public SSH and OpenPGP keys only. |
| `scripts/` | Codex setup, RAM-disk, media, branch, and NAS synchronization helpers. |
| `scripts/gh-register/` | GitHub organization runner reconciliation. Read its [README](scripts/gh-register/README.md) before use. |
| `vscode/` | Shared editor configuration. |

## Safety and validation

Inspect a helper before execution. Several scripts change runner registration, branches, mounted storage, or synchronized files. Keep credentials and private keys outside this repository.

Run the syntax checker for each changed script, then run `git diff --check`. Do not execute synchronization, registration, or branch helpers as routine tests.
Run `pwsh -NoProfile -File tests/Test-PowerShellSelection.ps1` and the same
fixture with `powershell.exe`. These tests inspect the script for TEMP/TMP
redirection, replace task registration with fixtures and never run RAM-disk setup.
