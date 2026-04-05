# powershell-toolkit

A personal collection of PowerShell utility scripts for Windows development and system management.

## Requirements

- Windows 10/11
- PowerShell 5.1 or 7.5+ depending on the script (see table below)

## Installation

Clone the repo:
```powershell
git clone https://github.com/youruser/powershell-toolkit "C:\Tools\scripts\powershell-toolkit"
```

Add the relevant version folders to your User PATH:
```powershell
$current = [Environment]::GetEnvironmentVariable("PATH", "User")
$ps5Path = "C:\Tools\scripts\powershell-toolkit\ps5"
$ps7Path = "C:\Tools\scripts\powershell-toolkit\ps7"
[Environment]::SetEnvironmentVariable("PATH", "$current;$ps5Path;$ps7Path", "User")
```

## License

MIT