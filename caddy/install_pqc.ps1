[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$CaddyBinary,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$BinarySha256,
    [Parameter(Mandatory)][string]$RootCertificate,
    [switch]$Retry
)

$ErrorActionPreference = 'Stop'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not [Security.Principal.WindowsPrincipal]::new($identity).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this cutover in an elevated PowerShell session.'
}
$service = Get-CimInstance Win32_Service -Filter "Name='caddy'"
$original = 'C:\Caddy\caddy.exe run --config C:\Caddy\Caddyfile'
if ($service.PathName -ne $original -or $service.StartName -ne 'LocalSystem' -or
    $service.State -ne 'Running') {
    throw 'The Windows service is not on the reviewed running configuration.'
}
$expectedRoot = '1B0ED91C28F0A15D9049DE23D147EC1DD2156327365BBD7549BB2675859E14EC'
$cert = [Security.Cryptography.X509Certificates.X509Certificate2]::new($RootCertificate)
if ($cert.GetCertHashString([Security.Cryptography.HashAlgorithmName]::SHA256) -ne $expectedRoot) {
    throw 'The supplied public root does not match the approved DER fingerprint.'
}
if ((Get-FileHash -LiteralPath $CaddyBinary -Algorithm SHA256).Hash -ne $BinarySha256) {
    throw 'The staged Caddy binary does not match its release receipt.'
}

$programData = [Environment]::GetFolderPath([Environment+SpecialFolder]::CommonApplicationData)
$parent = Join-Path $programData 'Elhaus'
$root = Join-Path $parent 'Caddy-PQC'
foreach ($directory in @($programData, $parent)) {
    if ((Test-Path -LiteralPath $directory) -and
        ((Get-Item -LiteralPath $directory -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Refuse a linked installation path.'
    }
}
if (Test-Path -LiteralPath $root) {
    if (-not $Retry -or ((Get-Item -LiteralPath $root -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Preserve the existing PQC path before a retry.'
    }
    $priorExe = Join-Path $root 'caddy.exe'
    if ((Get-FileHash -LiteralPath $priorExe -Algorithm SHA256).Hash -ne $BinarySha256) {
        throw 'The prior staged installation was not created by this cutover.'
    }
    $retained = Join-Path $parent ('Caddy-PQC-held-' + [Guid]::NewGuid().ToString('N'))
    $sourcePath = (Resolve-Path -LiteralPath $root).Path
    $parentPath = (Resolve-Path -LiteralPath $parent).Path
    if ($sourcePath -ne (Join-Path $parentPath 'Caddy-PQC') -or
        [IO.Path]::GetDirectoryName($retained) -ne $parentPath) {
        throw 'Unexpected prior installation path.'
    }
    Move-Item -LiteralPath $sourcePath -Destination $retained
    Write-Output "Retained the stopped candidate at $retained."
}
New-Item -Path $root -ItemType Directory | Out-Null
$acl = [Security.AccessControl.DirectorySecurity]::new()
$acl.SetAccessRuleProtection($true, $false)
foreach ($sid in @('S-1-5-18', 'S-1-5-32-544')) {
    $rule = [Security.AccessControl.FileSystemAccessRule]::new(
        [Security.Principal.SecurityIdentifier]::new($sid),
        'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
    $acl.AddAccessRule($rule)
}
Set-Acl -LiteralPath $root -AclObject $acl
$pki = Join-Path $root 'pki'
New-Item -Path $pki -ItemType Directory | Out-Null
$exe = Join-Path $root 'caddy.exe'
$cfg = Join-Path $root 'Caddyfile'
Copy-Item -LiteralPath $CaddyBinary -Destination $exe
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'imac.Caddyfile') -Destination $cfg
if ((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -ne $BinarySha256) {
    throw 'The installed Caddy binary does not match its release receipt.'
}
$wrapped = [Convert]::ToBase64String($cert.RawData, 'InsertLineBreaks')
$pem = "-----BEGIN CERTIFICATE-----`r`n$wrapped`r`n-----END CERTIFICATE-----`r`n"
[IO.File]::WriteAllText((Join-Path $pki 'Elhaus-LAN-PQC-RootCA.crt'), $pem)
& $exe validate --config $cfg --adapter caddyfile
if ($LASTEXITCODE) { throw 'Caddy rejected the candidate configuration.' }

function Set-ImagePath([string]$ImagePath) {
    $result = Invoke-CimMethod -InputObject $service -MethodName Change -Arguments @{PathName = $ImagePath}
    if ($result.ReturnValue) { throw "Windows service configuration failed with code $($result.ReturnValue)." }
}

$curl = Join-Path $env:SystemRoot 'System32\curl.exe'
function Get-Status([string]$Url) {
    $value = & $curl -s --noproxy '*' --max-time 4 -o NUL -w '%{http_code}' $Url
    if ($LASTEXITCODE) { return '000' }
    return $value
}
function Get-TrustedStatus([string]$Url) {
    (Invoke-WebRequest -Uri $Url -NoProxy -TimeoutSec 5 -MaximumRedirection 0).StatusCode
}
$localhost = Get-Status 'http://127.0.0.1/'
if ($localhost -eq '000') { throw 'The original localhost route is unavailable.' }
$firewallRule = 'Elhaus-Caddy-PQC-TrustedLAN'
if (Get-NetFirewallRule -Name $firewallRule -ErrorAction SilentlyContinue) {
    throw 'Preserve the existing candidate firewall rule before a retry.'
}
$firewallCreated = $false
$changed = $false
try {
    New-NetFirewallRule -Name $firewallRule -DisplayName 'Elhaus Caddy PQC from trusted LAN' `
        -Direction Inbound -Action Allow -Enabled True -Profile Any -Program $exe `
        -Protocol TCP -LocalPort 80,443 -RemoteAddress '10.0.0.0/24','172.16.0.0/24','192.168.0.0/24' |
        Out-Null
    $firewallCreated = $true
    Set-ImagePath ('"{0}" run --config "{1}" --adapter caddyfile' -f $exe, $cfg)
    $changed = $true
    Restart-Service -Name caddy -ErrorAction Stop
    $deadline = [DateTime]::UtcNow.AddSeconds(70)
    $probeFailure = $null
    do {
        try {
            $status = Get-TrustedStatus 'https://tf.imac.lan/'
            if ($status -eq 200) { break }
        } catch { $probeFailure = $_.Exception.Message }
        Start-Sleep -Seconds 2
    } while ([DateTime]::UtcNow -lt $deadline)
    if ($status -ne 200) {
        if ($probeFailure) { Write-Output $probeFailure }
        $log = Join-Path $root 'caddy.log'
        if (Test-Path -LiteralPath $log) {
            Get-Content -LiteralPath $log -Tail 18 |
                ForEach-Object { $_ -replace '/(account|challenge|order|authz|finalize)/[A-Za-z0-9_-]+', '/$1/[redacted]' }
        }
        throw 'The new Fractal route failed normal Windows TLS validation.'
    }
    if ((Get-Status 'http://127.0.0.1/') -ne $localhost) { throw 'The localhost route changed.' }
    Write-Output 'The original Caddy service serves the verified Fractal HTTPS route and the unchanged localhost route.'
} catch {
    try {
        if ($changed) {
            Set-ImagePath $original
            if ((Get-Service -Name caddy).Status -eq 'Stopped') { Start-Service -Name caddy }
            else { Restart-Service -Name caddy }
            if ((Get-Status 'http://127.0.0.1/') -ne $localhost) { throw 'Original service restoration failed.' }
        }
    } finally {
        if ($firewallCreated) { Remove-NetFirewallRule -Name $firewallRule }
    }
    throw
}
