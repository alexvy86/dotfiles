<#
.SYNOPSIS
Lints the files in this repo. CI runs this same script.

.DESCRIPTION
Runs every check even if an earlier one fails, and exits with 1 if any of them found problems.
If a tool isn't installed its check is skipped, except in CI, where that is a failure.

.PARAMETER Check
The check to run: 'shell' (ShellCheck), 'powershell' (PSScriptAnalyzer), 'markdown' (rumdl), or 'all' (default).

.EXAMPLE
pwsh -NoProfile -File scripts/lint.ps1

.EXAMPLE
pwsh -NoProfile -File scripts/lint.ps1 shell
#>
param(
    [ValidateSet('all', 'shell', 'powershell', 'markdown')]
    [string]$Check = 'all'
)

$ErrorActionPreference = 'Stop'

function Get-LintFile([string[]]$Path, [string[]]$Include) {
    # -Force is needed because PowerShell on Linux treats dot-folders like .chezmoiscripts
    # as hidden and skips them otherwise.
    Get-ChildItem -Path $Path -Include $Include -Recurse -Force -File | Resolve-Path -Relative
}

# Each check returns 'passed', 'failed', or 'skipped'.

function Invoke-ShellLint {
    if (-not (Get-Command shellcheck -ErrorAction SilentlyContinue)) {
        Write-Host 'ShellCheck is not installed.'
        return 'skipped'
    }

    # .shellcheckrc is picked up automatically. The optional style checks enabled there are only meant
    # as hints in the editor, so only fail for warnings and errors.
    # --shell=bash is the default for files that don't declare a shell.
    $files = @(Get-LintFile -Path home, tests -Include *.sh, *.sh.tmpl) + './install.sh'
    shellcheck --severity=warning --shell=bash @files | Out-Host
    return $LASTEXITCODE -eq 0 ? 'passed' : 'failed'
}

function Invoke-PowerShellLint {
    if (-not (Get-Module PSScriptAnalyzer -ListAvailable)) {
        Write-Host 'The PSScriptAnalyzer module is not installed.'
        return 'skipped'
    }

    # *.ps1.tmpl files and powershell-setup.ps1 contain chezmoi template syntax ({{ ... }})
    # that isn't valid PowerShell, so they can't be parsed.
    $results = Get-LintFile -Path home, scripts, tests -Include *.ps1 |
        Where-Object { $_ -notlike '*powershell-setup.ps1' } |
        ForEach-Object { Invoke-ScriptAnalyzer -Path $_ -Settings ./PSScriptAnalyzerSettings.psd1 }
    $results | Format-Table -AutoSize -Wrap RuleName, Severity, ScriptName, Line, Message | Out-Host
    return $results ? 'failed' : 'passed'
}

function Invoke-MarkdownLint {
    if (-not (Get-Command rumdl -ErrorAction SilentlyContinue)) {
        Write-Host 'rumdl is not installed.'
        return 'skipped'
    }

    # rumdl reads its rules from .markdownlint.yaml.
    $files = @(Get-LintFile -Path docs, home -Include *.md) + './CLAUDE.md' + './README.md'
    rumdl check --no-cache @files | Out-Host
    return $LASTEXITCODE -eq 0 ? 'passed' : 'failed'
}

$checks = [ordered]@{
    shell      = { Invoke-ShellLint }
    powershell = { Invoke-PowerShellLint }
    markdown   = { Invoke-MarkdownLint }
}
$colors = @{ passed = 'Green'; failed = 'Red'; skipped = 'Yellow' }

$failed = $false
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    foreach ($name in $checks.Keys | Where-Object { $Check -in 'all', $_ }) {
        $result = & $checks[$name]
        Write-Host -ForegroundColor $colors[$result] "${name}: $result"
        if ($result -eq 'failed' -or ($result -eq 'skipped' -and $env:CI)) { $failed = $true }
    }
} finally {
    Pop-Location
}

exit $failed ? 1 : 0
