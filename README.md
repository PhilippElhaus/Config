# Configuration Repository

Versioned shell, editor, public-key, runner, synchronization, and media helpers for Philipp's workstations. This repository does not contain private keys or runtime secrets.

Windows Terminal defaults to PowerShell 7. Its separate PowerShell 5.1 profile
remains available for compatibility. Keep this default when applying the
terminal settings. Do not replace unrelated local profiles or settings.
The legacy `scripts/InitRamDisk.ps1` installer prefers PowerShell 7 and
supports a Windows PowerShell 5.1 fallback. It also runs the storage payload.
Do not run it to update the separate IMAC18 logon task.

## Windows temporary storage

Keep the user `TEMP` and `TMP` in the local profile's `AppData\Local\Temp`.
Keep machine defaults at `%SystemRoot%\Temp`. The legacy IMAC18 ImDisk
driver allowed file writes but failed DOS path resolution with Win32 error 1.
This broke Node, Codex and WinGet. A driver update requires a full restart
and application tests on the new volume. Keep the defaults on C: so that
early startup and system services can run before R: is ready.

To migrate a previous installation, check the script used by each RAM-disk
task. Remove the old TEMP/TMP writes from each deployed copy before restoring
the four environment values. Preserve host-specific folders. Change only
the previous R: defaults. Notify Windows of the environment change and start
a fresh session. Check `[IO.Path]::GetTempPath()` and run
`node -p "require('fs').realpathSync.native(require('os').tmpdir())"`.
Both checks must resolve to the profile's temp directory.

### IMAC18 logon and optional RAM storage

The existing `InitRamDiskFolders` logon task runs as the signed-in user
with limited rights. It uses the installed PowerShell 7 executable with
`-NoLogo -NoProfile -NonInteractive -File "C:\Program Files\RamDiskSession\Initialize-RamDiskSession.ps1"`.
Deploy [the session script](scripts/Initialize-RamDiskSession.ps1) to that
administrator-owned folder and verify that the hashes match. Users need
read and execute access only. Keep the browser cache policies separate
from the logon action. Disable the toolkit's shared Temp folder option.

The task checks the ImDisk volume identity and creates the cache, installer,
Prefetch and ReadyBoot directories. It creates `R:\UserTemp` with access for
the current user, SYSTEM and Administrators. It leaves TEMP and TMP unchanged.
After a full restart, verify volume registration, folder permissions and
the applications that will use R:. Save persistent data elsewhere.

To opt in for a single ordinary PowerShell 7 session and its new children,
run this command **inside that session**.

```powershell
& 'C:\Program Files\RamDiskSession\Initialize-RamDiskSession.ps1' -UseForProcess
[IO.Path]::GetTempPath()
```

The command selects the profile temp directory if the volume, permissions,
1 GiB free-space threshold, volume GUID or Node native path check fails.
It checks once when invoked. Close the shell to end the override.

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
Run `pwsh -NoProfile -File tests/Test-RamDiskSession.ps1` as an ordinary
Windows user with the profile TEMP directory. It uses an empty local folder
for real permission checks and simulates disk and logon conditions.
