# This script must exit as fast as possible when pre-requisites are already
# met, so we only do the minimum necessary checks.

$ErrorActionPreference = "Stop"

# Send our own messages to stderr. This hook runs for many chezmoi commands (e.g. 'chezmoi cat',
# 'chezmoi data'), and anything it writes to stdout (Write-Host included) gets mixed with their output.

$wantedPackages = @(
    "git"  # used to find the latest revisions of github repositories
)

$missingPackages = @()

foreach ($package in $wantedPackages) {
    if (-not (Get-Command $package -ErrorAction SilentlyContinue)) {
        $missingPackages += $package
    }
}

if ($missingPackages.Count -eq 0) {
    exit 0
}

[Console]::Error.WriteLine("Installing missing packages with winget: $($missingPackages -join ', ')")

# Map package names to winget package IDs
$wingetPackageIds = @{
    "git"  = "Git.Git"
}

foreach ($package in $missingPackages) {
    $packageId = $wingetPackageIds[$package]
    if ($packageId) {
        [Console]::Error.WriteLine("Installing $package...")
        winget install --id $packageId --accept-source-agreements --accept-package-agreements --silent
    } else {
        Write-Error "No winget package ID mapping for: $package"
    }
}
