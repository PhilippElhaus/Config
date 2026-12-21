# Inspect only the maintained sources. Never run either installer.
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '../scripts/gh-register'
$linux = [IO.File]::ReadAllText((Join-Path $root 'install.sh')).Replace([string][char]13, '')
$windows = [IO.File]::ReadAllText((Join-Path $root 'install.ps1'))
$dispatch = @'
if [[ ${1:-} == --ops ]]; then
	shift
	exec /usr/local/bin/ops_listener.sh "$@"
fi
'@
$pos = $linux.IndexOf($dispatch.Replace([string][char]13, ''), [StringComparison]::Ordinal)
if ($pos -lt 0) { throw 'Ops dispatch must preserve all arguments.' }
$prefix = $linux.Substring(0,$pos)
if ($prefix -match 'GITHUB_PAT|/etc/|load_pat|elhaus-labs|ensure_runner ') {
    throw 'Ops dispatch must precede Labs credential loading and registration.'
}
foreach ($pair in @(@('3','f'),@('4','g'),@('5','h'))) {
    $expected = 'ensure_runner "NUC-LINUX-{0}" "/mnt/{1}"' -f $pair[0],$pair[1]
    if (!$linux.Contains($expected)) { throw 'Missing Labs runner path.' }
}
foreach ($pair in @(@('1','D'),@('2','E'))) {
    $expected = 'Ensure-Runner -RunnerName "NUC-WIN-{0}" -DriveLetter "{1}"' -f $pair[0],$pair[1]
    if (!$windows.Contains($expected)) { throw 'Missing Windows runner path.' }
}
if ([regex]::Matches($windows, '\bEnsure-Runner -RunnerName ').Count -ne 2 -or
    [regex]::Matches($linux, '(?m)^\s*ensure_runner "').Count -ne 3) {
    throw 'Labs registration must remain independent of Ops volumes.'
}
Write-Output 'Labs paths and early Ops dispatch passed.'
