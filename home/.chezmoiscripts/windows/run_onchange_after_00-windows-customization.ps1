$ErrorActionPreference = "Stop";
$StepName = "Updating registry settings";

$PowershellExecutable = "pwsh.exe"; # Use "powershell.exe" for Windows Powershell (<= 5.0). Might need to update the interpreters.ps1.command in .chezmoi.yaml.tmpl

# Self-elevate the script if required
# Taken from chezmoi's documentation: https://www.chezmoi.io/user-guide/machines/windows/
if (-Not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] 'Administrator')) {
  if ([int](Get-CimInstance -Class Win32_OperatingSystem | Select-Object -ExpandProperty BuildNumber) -ge 6000) {
    $CommandLine = "-File `"" + $MyInvocation.MyCommand.Path + "`" " + $MyInvocation.UnboundArguments;
    $process = Start-Process -Wait -PassThru -FilePath $PowershellExecutable -Verb Runas -ArgumentList $CommandLine;
    if ($process.ExitCode -ne 0) {
      Write-Host -ForegroundColor Red "$StepName - Error running elevated script";
      Exit $process.ExitCode;
    }
    Write-Host -ForegroundColor Green "$StepName - Done";
    Exit;
  }
}

Write-Host -ForegroundColor Cyan $StepName;

$settingsToChange = @();

# Enable long file paths. Applies to Windows 10 and 11.
$settingsToChange += @{
	Path         = "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem";
	Name         = "LongPathsEnabled";
	DesiredValue = 1;
};

# Disable browser tabs showing up in Alt-Tab. Applies to Windows 10 and 11.
$settingsToChange += @{
	Path         = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced";
	Name         = "MultiTaskingAltTabFilter";
	DesiredValue = 3;
};

# TODO: trying to set this specific Name fails with "Set-ItemProperty: Attempted to perform an unauthorized operation."
# Seems like it's due to Microsoft restricting which apps can change this setting:
# https://www.elevenforum.com/t/enable-or-disable-userchoice-protection-driver-ucpd-in-windows-11-and-10.24267/
# https://forums.mydigitallife.net/threads/taskbarda-widgets-registry-change-is-now-blocked.88547
# Maybe the solution here would work:
# https://forums.mydigitallife.net/threads/taskbarda-widgets-registry-change-is-now-blocked.88547/#post-1849025
# For now I have to disable it manually from Taskbar Settings.
# # Hide the "Widgets" button in the taskbar. Applies to Windows 11.
# $settingsToChange += @{
# 	Path         = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced";
# 	Name         = "TaskbarDa";
# 	DesiredValue = 0;
# };

# Hide the "TaskView" button in the taskbar. Applies to Windows 10 and 11.
$settingsToChange += @{
	Path         = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced";
	Name         = "ShowTaskViewButton";
	DesiredValue = 0;
};

# Hide the "Chat" button in the taskbar. Applies to Windows 11.
$settingsToChange += @{
	Path         = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced";
	Name         = "TaskbarMn";
	DesiredValue = 0;
};

# Left-align the Start Menu. Applies to Windows 11.
$settingsToChange += @{
	Path         = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced";
	Name         = "TaskbarAl";
	DesiredValue = 0;
};

# Show hidden files in Windows Explorer. Applies to Windows 10 and 11.
$settingsToChange += @{
	Path         = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced";
	Name         = "Hidden";
	DesiredValue = 1;
};

# Show file extensions in Windows Explorer. Applies to Windows 10 and 11.
$settingsToChange += @{
	Path         = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced";
	Name         = "HideFileExt";
	DesiredValue = 0;
};

# Disable new context menu in Windows 11.
# Not a fan, plus it might be related to crashes of explorer.exe I've experienced in my personal computer.
$settingsToChange += @{
	Path         = "HKCU:\Software\Classes\CLSID\{86CA1AA0-34AA-4E8B-A509-50C905BAE2A2}\InprocServer32";
	Name         = "(default)";
	DesiredValue = "";
};

# Disable transparency effects in Windows 11
# Just don't like it, plus it seems to imagine things or cache backgrounds that aren't there anymore.
$settingsToChange += @{
	Path         = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize";
	Name         = "EnableTransparency";
	DesiredValue = 0;
};

# Disable search box in Taskbar in Windows 11
# Just don't like it.
$settingsToChange += @{
	Path         = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search";
	Name         = "SearchboxTaskbarMode";
	DesiredValue = 0;
};

# Disable web results in Start Menu search in Windows 11
# Just don't like it and it makes results slower. Requires elevation.
$settingsToChange += @{
	Path         = "HKCU:\Software\Policies\Microsoft\Windows\Explorer";
	Name         = "DisableSearchBoxSuggestions";
	DesiredValue = 1;
};


# Enable "End task" in the taskbar right-click context menu. Applies to Windows 11.
# This is the setting in System -> Developer Settings -> "End task".
$settingsToChange += @{
	Path         = "HKCU:\Software\Microsoft\Windows\CurrentVersion\DeveloperSettings";
	Name         = "TaskbarEndTask";
	DesiredValue = 1;
};


# TODO: set key to cause SSH connections into a PC to run bash.exe instead of cmd.exe, i.e. conncet to WSL2
# New-ItemProperty -Path "HKLM:\SOFTWARE\OpenSSH" -Name DefaultShell -Value "C:\WINDOWS\System32\bash.exe" -PropertyType String -Force

# Apply registry changes. Try all of them, and fail at the end if something went wrong so chezmoi
# doesn't record this script as done and runs it again next time.
$failedSettings = @();
foreach ($setting in $settingsToChange) {
	$fullName = "$($setting.Path) -> $($setting.Name)";
	try {
		if (Test-Path -Path $setting.Path) {
			$propertyExists = $null -ne (Get-ItemProperty -Path $setting.Path -Name $setting.Name -ErrorAction SilentlyContinue);
			if ($propertyExists) {
				$currentValue = Get-ItemPropertyValue -Path $setting.Path -Name $setting.Name;
				if ($currentValue -eq $setting.DesiredValue) {
					Write-Host "$fullName already has the desired value '$($setting.DesiredValue)'";
					continue;
				}
				Write-Host "$fullName - Current value: '$currentValue' - New value: '$($setting.DesiredValue)'";
			} else {
				Write-Host "Creating new registry entry at $fullName with value '$($setting.DesiredValue)'";
			}
		} else {
			Write-Host "Creating new registry entry at $fullName with value '$($setting.DesiredValue)'";
			New-Item -Path $setting.Path -Force | Out-Null;
		}
		Set-ItemProperty -Path $setting.Path -Name $setting.Name -Value $setting.DesiredValue;
	} catch {
		Write-Host -ForegroundColor Red "Failed to update '$fullName': $_";
		$failedSettings += $fullName;
	}
}

if ($failedSettings.Count -gt 0) {
	Write-Host -ForegroundColor Red "$StepName - Failed to update $($failedSettings.Count) setting(s)";
} else {
	Write-Host -ForegroundColor Green "$StepName - Done";
}

# Pause so the output can be read when this runs in its own elevated window.
Write-Host "Press ENTER to continue";
Read-Host;

if ($failedSettings.Count -gt 0) { exit 1; }
