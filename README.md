# powershell-toolkit

A personal collection of PowerShell utility scripts for Windows development and system management.

## Requirements

- Windows 10/11
- PowerShell 5.1 or 7.5+ depending on the script (see table below)

## Installation

Clone the repo:
```powershell
git clone [https://github.com/youruser/powershell-toolkit](https://github.com/rlalance/powershell-toolkit.git) "C:\Tools\powershell-toolkit"
```

Add the relevant version folders to your User PATH:
```powershell
$current = [Environment]::GetEnvironmentVariable("PATH", "User")
$psuniversal = "C:\Tools\powershell-toolkit\universal"
$ps5 = "C:\Tools\powershell-toolkit\ps5"
$ps7 = "C:\Tools\powershell-toolkit\ps7"
[Environment]::SetEnvironmentVariable("PATH", "$current;$ps5;$ps7;$psuniversal", "User")
```

## License

MIT
