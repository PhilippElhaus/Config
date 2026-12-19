#Requires -Version 7.0
# Run as the signed-in user. Only -UseForProcess can change the calling process.
[CmdletBinding()]
param([switch]$UseForProcess)

$ErrorActionPreference = 'Stop'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$trusted = @($identity.User.Value, 'S-1-5-18', 'S-1-5-32-544')
$privateRoot = 'R:\UserTemp'

function Test-ImDiskVolume {
    $cfg = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\ImDisk' -ErrorAction SilentlyContinue
    if (!$cfg -or $cfg.WantedDrive -ne 82 -or !$cfg.RDMountCurrent -or !$cfg.VolumeID) { return $false }
    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='R:'" -OperationTimeoutSec 5
    if (!$disk -or $disk.DriveType -ne 3 -or $disk.FileSystem -ne 'NTFS' -or
        $disk.VolumeName -ne $cfg.Label -or $disk.VolumeSerialNumber -ne ('{0:X8}' -f $cfg.VolumeID)) {
        return $false
    }
    $null = & "$env:SystemRoot\System32\imdisk.exe" -l -m R: 2>&1
    return ($LASTEXITCODE -eq 0)
}

function Test-ProtectedParent([string]$Path) {
    $acl = Get-Acl -LiteralPath $Path
    if ($acl.GetOwner([Security.Principal.SecurityIdentifier]).Value -notin $trusted) { return $false }
    # Other users must not be able to delete a child or replace the root's permissions.
    $mask = 0x40 -bor 0x40000 -bor 0x80000 -bor 0x10000000
    foreach ($rule in $acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        if ($rule.AccessControlType -ne 'Allow' -or $rule.IdentityReference.Value -in $trusted -or
            ($rule.PropagationFlags -band [Security.AccessControl.PropagationFlags]::InheritOnly)) { continue }
        if ([int]$rule.FileSystemRights -band $mask) { return $false }
    }
    return $true
}

function Confirm-LocalFolder([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force
    if (!$item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Unexpected directory or link at $Path"
    }
}

function Confirm-PrivateFolder([string]$Path) {
    Confirm-LocalFolder $Path
    $acl = Get-Acl -LiteralPath $Path
    if (!$acl.AreAccessRulesProtected -or $acl.GetOwner([Security.Principal.SecurityIdentifier]).Value -ne $identity.User.Value) {
        throw 'Unexpected owner or inherited permissions.'
    }
    $rules = @($acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]))
    if ($rules.Count -ne $trusted.Count) { throw 'Unexpected number of directory access rules.' }
    foreach ($sid in $trusted) {
        $matchesSid = @($rules | Where-Object { $_.IdentityReference.Value -eq $sid })
        if ($matchesSid.Count -ne 1 -or $matchesSid[0].AccessControlType -ne 'Allow' -or
            $matchesSid[0].FileSystemRights -ne [Security.AccessControl.FileSystemRights]::FullControl -or
            $matchesSid[0].InheritanceFlags -ne [Security.AccessControl.InheritanceFlags]'ContainerInherit, ObjectInherit' -or
            $matchesSid[0].PropagationFlags -ne [Security.AccessControl.PropagationFlags]::None) {
            throw 'Unexpected permissions on private storage.'
        }
    }
}

function Initialize-PrivateFolder([string]$Path) {
    if (!(Test-Path -LiteralPath $Path)) {
        $acl = [Security.AccessControl.DirectorySecurity]::new()
        $acl.SetAccessRuleProtection($true, $false)
        foreach ($sid in $trusted) {
            $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
                [Security.Principal.SecurityIdentifier]::new($sid), 'FullControl',
                'ContainerInherit,ObjectInherit', 'None', 'Allow'))
        }
        [IO.FileSystemAclExtensions]::Create([IO.DirectoryInfo]::new($Path), $acl)
    }
    Confirm-PrivateFolder $Path
}

function Initialize-SessionFolders {
    foreach ($dir in 'R:\ChromeCache','R:\EdgeCache','R:\ChromeCodeCache','R:\Installer','R:\Prefetch','R:\Prefetch\ReadyBoot') {
        if (!(Test-Path -LiteralPath $dir)) { $null = [IO.Directory]::CreateDirectory($dir) }
        Confirm-LocalFolder $dir
    }
}

function Test-TempCompatibility([string]$Path) {
    if ([IO.DriveInfo]::new('R:\').AvailableFreeSpace -lt 1GB) { return $false }
    $volume = & "$env:SystemRoot\System32\mountvol.exe" R:\ /L 2>&1
    if ($LASTEXITCODE -ne 0 -or ($volume -join '').Trim() -notmatch '^\\\\\?\\Volume\{[a-f0-9-]{36}\}\\$') { return $false }
    $node = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'nodejs\node.exe'
    if (!(Test-Path -LiteralPath $node -PathType Leaf)) { return $false }
    $actual = & $node -p "require('node:fs').realpathSync.native(process.argv[1])" $Path 2>$null
    return ($LASTEXITCODE -eq 0 -and $actual -eq $Path)
}

function Start-RamDiskSession {
    if ($UseForProcess) {
        $fallback = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Temp'
        Confirm-LocalFolder $fallback
        $env:TEMP = $env:TMP = $fallback
    }
    if ([Security.Principal.WindowsPrincipal]::new($identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Use an ordinary user session.'
    }
    $attempts = if ($UseForProcess) { 1 } else { 15 }
    for ($i = 1; $i -le $attempts; $i++) {
        if (Test-ImDiskVolume) { break }
        if ($i -eq $attempts) { throw 'RAM disk unavailable or unexpected volume.' }
        Start-Sleep -Seconds 2
    }
    Confirm-LocalFolder 'R:\'
    if (!$UseForProcess) { Initialize-SessionFolders }
    if (!(Test-ProtectedParent 'R:\')) { throw 'RAM disk permits unsafe child replacement.' }
    if (!$UseForProcess) { Initialize-PrivateFolder $privateRoot }
    else {
        Confirm-PrivateFolder $privateRoot
        if (!(Test-TempCompatibility $privateRoot)) { throw 'RAM disk failed the space or path check.' }
        $env:TEMP = $env:TMP = $privateRoot
    }
}

try { Start-RamDiskSession }
catch {
    if (!$UseForProcess) { throw }
    Write-Warning "RAM storage unavailable. Retained the local temp directory. $($_.Exception.Message)"
}
