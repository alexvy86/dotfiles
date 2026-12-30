<#
.SYNOPSIS
Runs the tests in this repo (tests/test-*.sh). CI runs this same script.

.DESCRIPTION
Runs the tests in parallel, shows the output of the ones that fail, and exits with 1 if there are any.
A test can exit with 77 to report that it was skipped, for example because a tool it needs is missing.
In CI, that is a failure.

The verify-* scripts aren't included because they check the home folder after 'chezmoi apply', not the repo.

.PARAMETER Name
The test to run, without the 'test-' prefix and the extension. Runs all of them by default.

.EXAMPLE
pwsh -NoProfile -File scripts/test.ps1

.EXAMPLE
pwsh -NoProfile -File scripts/test.ps1 block-installs
#>
param(
    [string]$Name = '*'
)

$ErrorActionPreference = 'Stop'

function Get-BashPath {
    if (-not $IsWindows) { return 'bash' }

    # On Windows 'bash' can be the one that starts WSL, so find the one that comes with Git.
    # 'git --exec-path' returns '<Git folder>/<ucrt64 or mingw64>/libexec/git-core'.
    $path = Join-Path (git --exec-path) '../../../bin/bash.exe'
    if (-not (Test-Path $path)) { throw "Git Bash was not found at '$path'" }
    return (Resolve-Path $path).Path
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$tests = @(Get-ChildItem -Path (Join-Path $repoRoot 'tests') -Filter "test-$Name.sh")
if ($tests.Count -eq 0) { throw "No tests found for '$Name'" }

$bash = Get-BashPath
$colors = @{ passed = 'Green'; failed = 'Red'; skipped = 'Yellow' }

$results = $tests | ForEach-Object -Parallel {
    Set-Location $using:repoRoot
    $output = & $using:bash "tests/$($_.Name)" 2>&1 | Out-String
    [PSCustomObject]@{
        Name   = $_.BaseName -replace '^test-'
        Result = switch ($LASTEXITCODE) { 0 { 'passed' } 77 { 'skipped' } default { 'failed' } }
        Output = $output.TrimEnd()
    }
}

$failed = $false
foreach ($test in $results) {
    if ($test.Result -ne 'passed') { Write-Host $test.Output }
    Write-Host -ForegroundColor $colors[$test.Result] "$($test.Name): $($test.Result)"
    if ($test.Result -eq 'failed' -or ($test.Result -eq 'skipped' -and $env:CI)) { $failed = $true }
}

exit $failed ? 1 : 0
