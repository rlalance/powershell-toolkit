function Restart-Shell
{
    <#
    .SYNOPSIS
        Spawns a fresh PowerShell session of the same type and closes the current one.
        Automatically detects whether running in PowerShell 5 (powershell.exe) or PowerShell 7+ (pwsh.exe).
        Note: opens a new window rather than reusing the current terminal tab.

    .EXAMPLE
        Restart-Shell

        ============================================================
          Restarting Shell
          Detected: PowerShell 7.5.4 (pwsh)
        ============================================================
        # Current terminal closes, new pwsh window opens with fresh environment.
    #>

    $exe       = if ($PSVersionTable.PSVersion.Major -ge 7) { "pwsh" } else { "powershell" }
    $separator = "=" * 60

    Write-Host ""
    Write-Host $separator                                                      -ForegroundColor Cyan
    Write-Host "  Restarting Shell"                                            -ForegroundColor White
    Write-Host "  Detected: PowerShell $($PSVersionTable.PSVersion) ($exe)"   -ForegroundColor DarkGray
    Write-Host $separator                                                      -ForegroundColor Cyan
    Write-Host ""

    Start-Process $exe
    exit
}