# Notes

- This repo uses `chezmoi` with a `.chezmoiroot` file.
  Account for that when making changes inside `.chezmoitemplates` or `.chezmoiscripts`.
- Before committing, run `pwsh -NoProfile -File scripts/lint.ps1` and fix what it reports.
  If it skips a check because a tool is missing, tell the user instead of installing it.
