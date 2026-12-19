#Requires -Version 7.0
# Run as an ordinary Windows user. No RAM drive or scheduled task is required.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot '../scripts/Initialize-RamDiskSession.ps1'
$errorsFound = $null
$ast = [Management.Automation.Language.Parser]::ParseFile($source, [ref]$null, [ref]$errorsFound)
if ($errorsFound.Count) { throw 'Session script failed to parse.' }
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
if ([Security.Principal.WindowsPrincipal]::new($identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this test without elevation.'
}
$trusted = @($identity.User.Value, 'S-1-5-18', 'S-1-5-32-544')
$root = Get-Item -LiteralPath ([IO.Path]::GetTempPath()) -Force
$local = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Temp'
if ($root.FullName.TrimEnd('\') -ne $local -or $root.PSDrive.Name -eq 'D' -or $root.LinkType) {
    throw 'Use the local profile TEMP directory.'
}
$fixture = Join-Path $local ('config-ram-' + [guid]::NewGuid().ToString('N'))
if (Test-Path -LiteralPath $fixture) { throw 'Fixture already exists.' }

# Load only the functions under test. Replace hardware access and cache provisioning.
$definitions = @($ast.EndBlock.Statements | Where-Object { $_ -is [Management.Automation.Language.FunctionDefinitionAst] })
foreach ($name in 'Test-ProtectedParent','Confirm-LocalFolder','Confirm-PrivateFolder','Initialize-PrivateFolder',
                  'Start-RamDiskSession','Test-ImDiskVolume','Test-TempCompatibility') {
    $def = @($definitions | Where-Object Name -eq $name)
    if ($def.Count -ne 1) { throw "Missing $name" }
    . ([scriptblock]::Create($def[0].Extent.Text))
}
$entry = $ast.EndBlock.Statements[-1]
if ($entry -isnot [Management.Automation.Language.TryStatementAst]) { throw 'Expected the fallback handler.' }
$runSession = [scriptblock]::Create($entry.Extent.Text)
function Assert-Rejected([scriptblock]$Run, [string]$Expected) {
    try { & $Run } catch {
        if ($_.Exception.Message -like $Expected) { return }
        throw
    }
    throw "Expected rejection matching $Expected"
}

$savedTemp = $env:TEMP
$savedTmp = $env:TMP
try {
    Initialize-PrivateFolder $fixture
    Initialize-PrivateFolder $fixture
    if (!(Test-ProtectedParent $fixture)) { throw 'Rejected a private parent.' }
    $acl = Get-Acl -LiteralPath $fixture
    $sids = $acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]).IdentityReference.Value
    if (!$acl.AreAccessRulesProtected -or (Compare-Object $trusted $sids)) { throw 'Wrong principals.' }

    # Change an in-memory copy only. Never grant another user access to the disk fixture.
    & {
        $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
            [Security.Principal.SecurityIdentifier]::new('S-1-1-0'), 'DeleteSubdirectoriesAndFiles', 'Allow'))
        function Get-Acl { param($LiteralPath) $acl }
        if (Test-ProtectedParent $fixture) { throw 'Accepted an unsafe parent.' }
        Assert-Rejected { Confirm-PrivateFolder $fixture } '*access rules*'
    }
    & {
        function Get-Item { param($LiteralPath,[switch]$Force) [pscustomobject]@{ PSIsContainer=$true; Attributes=1024 } }
        Assert-Rejected { Confirm-PrivateFolder $fixture } '*link*'
    }
    & {
        function Get-ItemProperty { @{ WantedDrive=82; RDMountCurrent=1; VolumeID=1; Label='RAM Disk' } }
        function Get-CimInstance { @{ DriveType=3; FileSystem='NTFS'; VolumeName='RAM Disk'; VolumeSerialNumber='00000002' } }
        if (Test-ImDiskVolume) { throw 'Accepted another disk with the same label.' }
    }
    & {
        # The free-space guard must reject a full disk before any external tool runs.
        $check = ($definitions | Where-Object Name -eq 'Test-TempCompatibility').Extent.Text
        $probe = "[IO.DriveInfo]::new('R:\').AvailableFreeSpace"
        if (!$check.Contains($probe)) { throw 'Update the free-space fixture.' }
        . ([scriptblock]::Create($check.Replace($probe, '512MB')))
        if (Test-TempCompatibility $fixture) { throw 'Accepted a full volume.' }
    }

    & {
        $privateRoot = $fixture
        $calls = [Collections.Generic.List[string]]::new()
        function Test-ImDiskVolume { $calls.Add('disk'); return ($scenario -ne 'absent') }
        function Confirm-LocalFolder {
            param($Path)
            if ($Path -notin 'R:\',$local,$fixture) { throw "Unexpected path $Path" }
            if ($scenario -eq 'linked' -and $Path -eq $fixture) { throw 'Linked directory.' }
        }
        function Test-ProtectedParent { return ($scenario -ne 'unsafe') }
        function Initialize-SessionFolders { $calls.Add('folders') }
        function Test-TempCompatibility { $calls.Add('probe'); return ($scenario -eq 'ready') }
        $UseForProcess = $false
        $scenario = 'logon'
        & $runSession
        if (($calls -join ',') -ne 'disk,folders' -or $env:TEMP -ne $savedTemp -or $env:TMP -ne $savedTmp) {
            throw 'Logon must prepare folders without redirecting TEMP or TMP.'
        }
        $UseForProcess = $true
        foreach ($scenario in 'ready','absent','unsafe','linked','incompatible') {
            $calls.Clear()
            $env:TEMP = $env:TMP = $fixture
            if ($scenario -eq 'ready') { $env:TEMP = $env:TMP = $local }
            $warnings = @(& $runSession 3>&1)
            $target = if ($scenario -eq 'ready') { $fixture } else { $local }
            $expected = if ($scenario -in 'incompatible','ready') { 'disk,probe' } else { 'disk' }
            if ($env:TEMP -ne $target -or $env:TMP -ne $target -or ($calls -join ',') -ne $expected -or
                $warnings.Count -ne [int]($scenario -ne 'ready')) { throw "Wrong process decision for $scenario" }
        }
    }
    'RAM-disk permission, identity, logon and process fallback tests passed.'
} finally {
    $env:TEMP = $savedTemp
    $env:TMP = $savedTmp
    if (Test-Path -LiteralPath $fixture) {
        $item = Get-Item -LiteralPath $fixture -Force
        if ($item.LinkType -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            $item.FullName -ne $fixture -or $item.Parent.FullName -ne $local -or $item.Name -notmatch '^config-ram-[0-9a-f]{32}$' -or
            (Get-Acl -LiteralPath $fixture).GetOwner([Security.Principal.SecurityIdentifier]).Value -ne $identity.User.Value -or
            @(Get-ChildItem -LiteralPath $fixture -Force).Count) { throw 'Preserved unexpected fixture content.' }
        [IO.Directory]::Delete($item.FullName, $false)
    }
}
