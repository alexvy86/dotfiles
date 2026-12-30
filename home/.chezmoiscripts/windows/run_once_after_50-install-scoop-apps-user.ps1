$StepName = "Installing scoop apps - user scope";
Write-Host -ForegroundColor Cyan $StepName;

function Update-Path {
  $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") +
              ";" +
              [System.Environment]::GetEnvironmentVariable("Path","User")
}

Update-Path;

# Note: some things are installed with scoop in in the general powershell setup script
# because they need to be installed with a different technology in Unix.

# Error out if scoop is not installed
Get-Command "scoop" -ErrorAction Stop | Out-Null;

$apps = @(
  # From "main" bucket
  "bat"
  "eza"
  # Not really using deno, skip it for now
  # "deno"
  "duf"
  "ffmpeg"
  "fnm"
  "fzf"
  "navi"
  "rumdl"
  "shellcheck"
  # From "extras" bucket
  "beyondcompare"
  # From "nerd-fonts" bucket
  "CascadiaCode-NF"
  "FiraCode-NF"
);

# Try to install everything, and fail at the end if something went wrong so chezmoi
# doesn't record this script as done and runs it again next time.
# scoop exits with 0 for apps that are already installed.
$failedApps = @();
foreach ($app in $apps) {
  scoop install --no-update-scoop $app;
  if ($LASTEXITCODE -ne 0) { $failedApps += $app; }
}
if ($failedApps.Count -gt 0) { throw "Failed to install scoop apps: '$($failedApps -join "', '")'" }

Write-Host -ForegroundColor Green "$StepName - Done";
