function Get-SystemSpecs
{
    <#
    .SYNOPSIS
        Displays a clean summary of computer hardware and OS specs.

    .EXAMPLE
        Get-SystemSpecs

        ============================================================
          SYSTEM SPECIFICATIONS
          2026-03-05 11:15:00
        ============================================================

          [ System ]
          ----------------------------------------
          Computer:              DESKTOP-C13144
          Manufacturer:          Dell Inc.
          Model:                 Latitude 5540
          Domain/Workgroup:      WORKGROUP

          [ Operating System ]
          ----------------------------------------
          OS:                    Microsoft Windows 11 Pro
          Version:               10.0.22631
          Architecture:          64-bit
          Install Date:          2024-01-15
          Last Boot:             2026-03-05 08:30

          [ CPU ]
          ----------------------------------------
          Name:                  Intel(R) Core(TM) i7-1365U
          Cores:                 10 cores / 12 threads
          Max Speed:             1700 MHz

          [ Memory ]
          ----------------------------------------
          Total RAM:             32 GB
          Available:             18.4 GB

          [ Disks ]
          ----------------------------------------
          C: OS                  245.3 GB free of 476.9 GB (49% used)

          [ GPU ]
          ----------------------------------------
          Name:                  Intel(R) Iris(R) Xe Graphics
          Driver Version:        31.0.101.5333

          [ Profile ]
          ----------------------------------------
          CurrentUserCurrentHost: C:\Users\Richard\Documents\PowerShell\Microsoft.PowerShell_profile.ps1
          CurrentUserAllHosts:    C:\Users\Richard\Documents\PowerShell\profile.ps1
          AllUsersCurrentHost:    C:\ProgramData\Microsoft\PowerShell\Microsoft.PowerShell_profile.ps1
          AllUsersAllHosts:       C:\ProgramData\Microsoft\PowerShell\profile.ps1

        ============================================================
    #>

    $os      = Get-CimInstance Win32_OperatingSystem
    $cpu     = Get-CimInstance Win32_Processor
    $ram     = Get-CimInstance Win32_PhysicalMemory
    $disk    = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3"
    $gpu     = Get-CimInstance Win32_VideoController
    $board   = Get-CimInstance Win32_ComputerSystem

    $totalRam  = [math]::Round(($ram | Measure-Object -Property Capacity -Sum).Sum / 1GB, 1)
    $separator = "=" * 60
    $subline   = "-" * 40

    Write-Host ""
    Write-Host $separator                                        -ForegroundColor Cyan
    Write-Host "  SYSTEM SPECIFICATIONS"                         -ForegroundColor White
    Write-Host "  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"    -ForegroundColor DarkGray
    Write-Host $separator                                        -ForegroundColor Cyan

    # System
    Write-Host ""
    Write-Host "  [ System ]"                                    -ForegroundColor DarkCyan
    Write-Host "  $subline"                                      -ForegroundColor DarkGray
    Write-Host ("  {0,-22} {1}" -f "Computer:",         $board.Name)         -ForegroundColor Gray
    Write-Host ("  {0,-22} {1}" -f "Manufacturer:",     $board.Manufacturer) -ForegroundColor Gray
    Write-Host ("  {0,-22} {1}" -f "Model:",            $board.Model)        -ForegroundColor Gray
    Write-Host ("  {0,-22} {1}" -f "Domain/Workgroup:", $board.Domain)       -ForegroundColor Gray

    # OS
    Write-Host ""
    Write-Host "  [ Operating System ]"                          -ForegroundColor DarkYellow
    Write-Host "  $subline"                                      -ForegroundColor DarkGray
    Write-Host ("  {0,-22} {1}" -f "OS:",           $os.Caption)                              -ForegroundColor Gray
    Write-Host ("  {0,-22} {1}" -f "Version:",      $os.Version)                              -ForegroundColor Gray
    Write-Host ("  {0,-22} {1}" -f "Architecture:", $os.OSArchitecture)                       -ForegroundColor Gray
    Write-Host ("  {0,-22} {1}" -f "Install Date:", $os.InstallDate.ToString('yyyy-MM-dd'))   -ForegroundColor Gray
    Write-Host ("  {0,-22} {1}" -f "Last Boot:",    $os.LastBootUpTime.ToString('yyyy-MM-dd HH:mm')) -ForegroundColor Gray

    # CPU
    Write-Host ""
    Write-Host "  [ CPU ]"                                       -ForegroundColor DarkMagenta
    Write-Host "  $subline"                                      -ForegroundColor DarkGray
    Write-Host ("  {0,-22} {1}" -f "Name:",      $cpu.Name.Trim())                                                        -ForegroundColor Gray
    Write-Host ("  {0,-22} {1}" -f "Cores:",     "$($cpu.NumberOfCores) cores / $($cpu.NumberOfLogicalProcessors) threads") -ForegroundColor Gray
    Write-Host ("  {0,-22} {1}" -f "Max Speed:", "$($cpu.MaxClockSpeed) MHz")                                              -ForegroundColor Gray

    # RAM
    Write-Host ""
    Write-Host "  [ Memory ]"                                    -ForegroundColor DarkGreen
    Write-Host "  $subline"                                      -ForegroundColor DarkGray
    Write-Host ("  {0,-22} {1}" -f "Total RAM:",  "$totalRam GB")                                                  -ForegroundColor Gray
    Write-Host ("  {0,-22} {1}" -f "Available:",  "$([math]::Round($os.FreePhysicalMemory / 1MB, 1)) GB")          -ForegroundColor Gray

    # Disks
    Write-Host ""
    Write-Host "  [ Disks ]"                                     -ForegroundColor DarkCyan
    Write-Host "  $subline"                                      -ForegroundColor DarkGray
    foreach ($d in $disk)
    {
        $totalGB = [math]::Round($d.Size / 1GB, 1)
        $freeGB  = [math]::Round($d.FreeSpace / 1GB, 1)
        $usedPct = [math]::Round((($d.Size - $d.FreeSpace) / $d.Size) * 100, 0)
        $label   = "$($d.DeviceID) $($d.VolumeName):"
        Write-Host ("  {0,-22} {1}" -f $label, "$freeGB GB free of $totalGB GB ($usedPct% used)") -ForegroundColor Gray
    }

    # GPU
    Write-Host ""
    Write-Host "  [ GPU ]"                                       -ForegroundColor DarkYellow
    Write-Host "  $subline"                                      -ForegroundColor DarkGray
    foreach ($g in $gpu)
    {
        Write-Host ("  {0,-22} {1}" -f "Name:",           $g.Name)          -ForegroundColor Gray
        Write-Host ("  {0,-22} {1}" -f "Driver Version:", $g.DriverVersion) -ForegroundColor Gray
    }

    # Profile
    Write-Host ""
    Write-Host "  [ Profile ]"                                   -ForegroundColor DarkBlue
    Write-Host "  $subline"                                      -ForegroundColor DarkGray
    Write-Host ("  {0,-27} {1}" -f "CurrentUserCurrentHost:", $PROFILE.CurrentUserCurrentHost) -ForegroundColor Gray
    Write-Host ("  {0,-27} {1}" -f "CurrentUserAllHosts:",    $PROFILE.CurrentUserAllHosts)    -ForegroundColor Gray
    Write-Host ("  {0,-27} {1}" -f "AllUsersCurrentHost:",    $PROFILE.AllUsersCurrentHost)    -ForegroundColor Gray
    Write-Host ("  {0,-27} {1}" -f "AllUsersAllHosts:",       $PROFILE.AllUsersAllHosts)       -ForegroundColor Gray

    Write-Host ""
    Write-Host $separator                                        -ForegroundColor Cyan
    Write-Host ""
}