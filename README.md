<!-- markdownlint-configure-file { "MD024": { "siblings_only": true } } -->

# Dotfiles

My `dotfiles` repository, managed with [ChezMoi](https://www.chezmoi.io/).

## 0. Pre-requisites

### Unix

1. `git`
1. `curl`

Both are installed in most Unix systems by default, and a pre-source-state hook also ensures they are available.

### Windows

1. `git`
1. `winget`
    - Install the [`App Installer`](https://apps.microsoft.com/detail/9nblggh4nns1?hl=en-US&gl=US) app from the Microsoft Store.
    It includes the `winget` executable.
    I haven't found a way to automate its installation here, so it needs to be done manually beforehand.

A pre-source-state hook ensures that `git` is installed.

### Notes

Git is required so chezmoi externals of type `git-repo` can be downloaded, which happens before chezmoi starts running
scripts, so installing Git with it is not enough.

At some point I suggested that the `PowerShell` app also be installed from the Microsoft Store but
then became aware of some [limitations](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows?view=powershell-7.3#installing-from-the-microsoft-store).
Now the chezmoi setup installs the `PowerShell` MSIX through `winget`.

## 1. Install chezmoi

[Official instructions](https://www.chezmoi.io/install/).
Remember to make sure the path where `chezmoi` was installed is in your active PATH, which probably requires a restart
of your terminal after running either command below.

### Unix

Run the following line in the console

```bash
sh -c "$(curl -fsLS https://get.chezmoi.io)"
```

### Windows

```PowerShell
winget install --exact --id twpayne.chezmoi --source winget;
```

## 2. Install the dotfiles

### Unix and Windows

`--guess-repo-url=false` is necessary because otherwise chezmoi rewrites the repo URL in a way that tries to
authenticate to the repo, which is public, so there is no need to authenticate.

```bash
chezmoi init --guess-repo-url=false --verbose https://github.com/alexvy86/dotfiles.git
```

Then

```bash
chezmoi apply
```

In Windows, install the apps I like by default with

```pwsh
install-apps;
```

## Testing changes to the main chezmoi config template

This command is useful for testing changes to the `.chezmoi.yaml.tmpl` file,
since space-handling with the template syntax is a *pain* to use correctly.

### Unix

```bash
cat /path/to/.chezmoi.yaml.tmpl | chezmoi execute-template --init
```

### Windows

```PowerShell
Get-Content -Path /path/to/.chezmoi.yaml.tmpl | chezmoi execute-template --init
```

`chezmoi execute-template --init` can also take `--promptString <name>=<value>` but it also applies to the `promptString`
function inside a template, not to `promptStringOnce`.

## Linting

[`scripts/lint.ps1`](./scripts/lint.ps1) lints the files in this repo.
[CI](./.github/workflows/lint.yml) runs the same script. To run it locally:

```bash
pwsh -NoProfile -File scripts/lint.ps1
```

To run only one of the checks, add its name at the end of the command:

- `shell`: **ShellCheck** over `*.sh`/`*.sh.tmpl`, gated at `--severity=warning`.
  Config lives in [`.shellcheckrc`](./.shellcheckrc).
- `powershell`: **PSScriptAnalyzer** over plain `*.ps1` files.
  Rule selection lives in [`PSScriptAnalyzerSettings.psd1`](./PSScriptAnalyzerSettings.psd1).
- `markdown`: **rumdl** over `*.md` files. Config lives in [`.markdownlint.yaml`](./.markdownlint.yaml).

The script skips the check for any tool that is missing. Applying these dotfiles installs ShellCheck and rumdl,
but not PSScriptAnalyzer. To install that one, run `Install-Module PSScriptAnalyzer` in PowerShell.

## Tests

[`scripts/test.ps1`](./scripts/test.ps1) runs the tests in this repo, which are the `tests/test-*.sh` files.
[CI](./.github/workflows/test.yml) runs the same script. To run it locally:

```bash
pwsh -NoProfile -File scripts/test.ps1
```

To run only one of the tests, add its name at the end of the command, for example `block-installs`.

The `tests/verify-*` scripts are different: they check the home folder after `chezmoi apply`, and only run in
[the installation workflow](./.github/workflows/test-install.yml).

## Notes

For Windows systems, [the Windows Terminal settings][windows-terminal-settings-file] assume that the Ubuntu distribution
for WSL has been installed from the Microsoft Store.
If that's not the case, the profile to launch Ubuntu might not show up in the profile dropdown in Windows Terminal.

<!-- Links -->
[windows-terminal-settings-file]: ./home/AppData/Local/Packages/Microsoft.WindowsTerminal_8wekyb3d8bbwe/LocalState/settings.json
