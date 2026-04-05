<#
.SYNOPSIS
    Detects and optionally unlocks files locked by running processes.

.DESCRIPTION
    Scans a directory for locked files and identifies which processes are holding locks.
    Can optionally terminate locking processes or force-delete locked files after backup.
    Safe by design - requires explicit confirmation before taking action.

.PARAMETER SearchRoot
    Root directory to scan for locked files. Defaults to current directory.

.PARAMETER SubfolderFilter
    If specified, only scans subdirectories matching this name (e.g., 'target', 'bin', 'obj').
    Default is to scan the entire SearchRoot.

.PARAMETER UnlockMode
    Choose unlock strategy:
    - 'Detect' (default): Report locked files only, no action taken
    - 'KillProcess': Attempt to terminate locking processes
    - 'ForceDelete': Attempt to forcefully delete locked files (backup first)

.PARAMETER Extension
    File extension to filter by (e.g., '.jar', '.dll', '.exe'). Omit to check all files.

.PARAMETER ProcessFilter
    List of process names to check as likely locking candidates.
    Defaults to common development processes: java, javaw, idea64, devenv, rider64, node.

.PARAMETER BackupDir
    Directory for backup before force-delete. Defaults to [TEMP]\LockedFiles-Backup-[timestamp].

.EXAMPLE
    .\Find-LockedFiles.ps1 -SearchRoot "C:\project" -UnlockMode Detect

    ============================================================
    Locked Files Report
    ============================================================
      SearchRoot:      C:\project
      SubfolderFilter: (none)
      UnlockMode:      Detect
      Time:            2025-03-24 14:23:45

    Checking for locked files...
    ============================================================

    FOUND 3 LOCKED FILE(S):

      [LOCKED] C:\project\module-a\target\classes\com\example\Main.class
          Process: java.exe (PID 12345)

    ============================================================
    Summary: 3 locked file(s) found. No action taken (Detect mode).

.EXAMPLE
    .\Find-LockedFiles.ps1 -SearchRoot "C:\project" -SubfolderFilter "bin" -UnlockMode KillProcess -ProcessFilter "devenv","rider64"

    [... detection output ...]

    Proceed with KillProcess for 3 file(s)? (y/n): y

    Terminating locking processes...
      Stopping: devenv.exe (PID 9876)...

    Successfully terminated locking processes.
    ============================================================
#>

param(
    [string]$SearchRoot = (Get-Location).Path,
    [string]$SubfolderFilter,
    [ValidateSet('Detect', 'KillProcess', 'ForceDelete')]
    [string]$UnlockMode = 'Detect',
    [string]$Extension,
    [string[]]$ProcessFilter = @('java', 'javaw', 'idea64', 'devenv', 'rider64', 'node'),
    [string]$BackupDir
)

# ============================================================
# Helper Functions
# ============================================================

function Get-LockedFileInfo
{
    <#
    .SYNOPSIS
        Attempts to determine if a file is locked and by which process.

    .PARAMETER FilePath
        Full path to the file to check.

    .PARAMETER ProcessFilter
        List of process names to check as likely locking candidates.

    .OUTPUTS
        PSCustomObject with properties: IsLocked, ProcessName, ProcessId, FilePath
    #>
    param(
        [string]$FilePath,
        [string[]]$ProcessFilter
    )

    $isLocked       = $false
    $lockingProcess = $null
    $lockingPid     = $null

    try
    {
        $fileHandle = [System.IO.File]::Open(
            $FilePath,
            [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::Read,
            [System.IO.FileShare]::None
        )
        $fileHandle.Close()
        $isLocked = $false
    }
    catch [System.IO.IOException]
    {
        $isLocked = $true

        $candidates = [System.Collections.Generic.List[object]]::new()
        foreach ($name in $ProcessFilter)
        {
            $found = @(Get-Process -Name $name -ErrorAction SilentlyContinue)
            foreach ($p in $found) { $candidates.Add($p) }
        }

        if ($candidates.Count -gt 0)
        {
            $lockingProcess = $candidates[0].Name
            $lockingPid     = $candidates[0].Id
        }
    }
    catch
    {
        $isLocked = $true
    }

    return [PSCustomObject]@{
        IsLocked    = $isLocked
        ProcessName = $lockingProcess
        ProcessId   = $lockingPid
        FilePath    = $FilePath
    }
}

function Get-DirectoriesToScan
{
    <#
    .SYNOPSIS
        Returns list of directories to scan, optionally filtered by subfolder name.
    #>
    param(
        [string]$Root,
        [string]$SubfolderFilter
    )

    if ($SubfolderFilter)
    {
        return @(Get-ChildItem -Path $Root -Directory -Filter $SubfolderFilter -Recurse -ErrorAction SilentlyContinue |
            Select-Object -ExpandProperty FullName)
    }
    else
    {
        return @($Root)
    }
}

function Invoke-UnlockProcess
{
    <#
    .SYNOPSIS
        Attempts to unlock files by terminating locking processes.
    #>
    param([System.Collections.Generic.List[PSCustomObject]]$LockedFiles)

    $uniqueProcesses = $LockedFiles |
        Where-Object { $null -ne $_.ProcessId } |
        Select-Object -Unique -ExpandProperty ProcessId

    if (-not $uniqueProcesses -or @($uniqueProcesses).Count -eq 0)
    {
        Write-Host "  No identifiable locking processes found. Unable to proceed with KillProcess mode." -ForegroundColor Yellow
        return $false
    }

    Write-Host ""
    Write-Host "  Terminating locking processes..." -ForegroundColor Cyan

    foreach ($processId in $uniqueProcesses)
    {
        try
        {
            $proc = Get-Process -Id $processId -ErrorAction SilentlyContinue
            if ($proc)
            {
                Write-Host "  Stopping: $($proc.Name) (PID $processId)..." -ForegroundColor Gray
                Stop-Process -Id $processId -Force -ErrorAction SilentlyContinue
                Start-Sleep -Milliseconds 500
            }
        }
        catch
        {
            Write-Host "  [WARN] Could not stop PID $processId - $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }

    return $true
}

function Invoke-ForceDeleteLocked
{
    <#
    .SYNOPSIS
        Forcefully deletes locked files after backing them up.
    #>
    param(
        [System.Collections.Generic.List[PSCustomObject]]$LockedFiles,
        [string]$BackupPath
    )

    if (-not (Test-Path $BackupPath))
    {
        New-Item -ItemType Directory -Path $BackupPath -Force | Out-Null
        Write-Host "  Created backup directory: $BackupPath" -ForegroundColor Green
    }

    Write-Host ""
    Write-Host "  Backing up locked files to: $BackupPath" -ForegroundColor Cyan
    $backedUp = 0

    foreach ($file in $LockedFiles)
    {
        try
        {
            $dest = Join-Path $BackupPath (Split-Path $file.FilePath -Leaf)
            Copy-Item -Path $file.FilePath -Destination $dest -Force -ErrorAction SilentlyContinue
            $backedUp++
        }
        catch
        {
            Write-Host "  [WARN] Backup failed for $($file.FilePath): $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }

    Write-Host "  Backed up $backedUp file(s)." -ForegroundColor Green
    Write-Host ""
    Write-Host "  Attempting to delete locked files..." -ForegroundColor Cyan

    $deleted = 0

    foreach ($file in $LockedFiles)
    {
        try
        {
            Remove-Item -Path $file.FilePath -Force -ErrorAction Stop
            Write-Host "  [OK] Deleted: $(Split-Path $file.FilePath -Leaf)" -ForegroundColor Green
            $deleted++
        }
        catch
        {
            Write-Host "  [FAIL] Could not delete $($file.FilePath): $($_.Exception.Message)" -ForegroundColor Red
        }
    }

    Write-Host ""
    Write-Host "  Deleted $deleted/$($LockedFiles.Count) file(s)." -ForegroundColor Green
    return $deleted -gt 0
}

# ============================================================
# Main Script
# ============================================================

$separator    = "=" * 60
$filterLabel  = if ($SubfolderFilter) { $SubfolderFilter } else { "(none)" }

Write-Host ""
Write-Host $separator                                                                          -ForegroundColor Cyan
Write-Host "  Locked Files Report"                                                             -ForegroundColor White
Write-Host $separator                                                                          -ForegroundColor Cyan
Write-Host ""
Write-Host ("  {0,-18} {1}" -f "SearchRoot:",      $SearchRoot)                               -ForegroundColor Gray
Write-Host ("  {0,-18} {1}" -f "SubfolderFilter:", $filterLabel)                              -ForegroundColor Gray
Write-Host ("  {0,-18} {1}" -f "UnlockMode:",      $UnlockMode)                               -ForegroundColor Gray
Write-Host ("  {0,-18} {1}" -f "ProcessFilter:",   ($ProcessFilter -join ', '))               -ForegroundColor Gray
Write-Host ("  {0,-18} {1}" -f "Time:",            (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))  -ForegroundColor Gray
Write-Host ""

if (-not (Test-Path $SearchRoot -PathType Container))
{
    Write-Host "  ERROR: SearchRoot does not exist: $SearchRoot" -ForegroundColor Red
    exit 1
}

Write-Host "  Checking for locked files..." -ForegroundColor Cyan
Write-Host $separator                       -ForegroundColor Cyan
Write-Host ""

$dirsToScan = Get-DirectoriesToScan -Root $SearchRoot -SubfolderFilter $SubfolderFilter

if ($dirsToScan.Count -eq 0)
{
    Write-Host "  No directories to scan found." -ForegroundColor Yellow
    exit 0
}

$allLockedFiles = [System.Collections.Generic.List[PSCustomObject]]::new()

foreach ($dir in $dirsToScan)
{
    $filesToCheck = @(Get-ChildItem -Path $dir -File -Recurse -ErrorAction SilentlyContinue)

    if ($Extension)
    {
        $filesToCheck = $filesToCheck | Where-Object { $_.Extension -eq $Extension }
    }

    foreach ($file in $filesToCheck)
    {
        $fileInfo = Get-LockedFileInfo -FilePath $file.FullName -ProcessFilter $ProcessFilter
        if ($fileInfo.IsLocked)
        {
            $allLockedFiles.Add($fileInfo)
        }
    }
}

if ($allLockedFiles.Count -eq 0)
{
    Write-Host "  No locked files detected." -ForegroundColor Green
    Write-Host ""
    exit 0
}

Write-Host "  FOUND $($allLockedFiles.Count) LOCKED FILE(S):" -ForegroundColor Red
Write-Host ""

foreach ($file in $allLockedFiles)
{
    Write-Host "  [LOCKED] $($file.FilePath)" -ForegroundColor Red
    if ($file.ProcessName)
    {
        Write-Host "      Process: $($file.ProcessName) (PID $($file.ProcessId))" -ForegroundColor Yellow
    }
    else
    {
        Write-Host "      Process: Unknown (locked by system or other process)" -ForegroundColor Yellow
    }
    Write-Host ""
}

Write-Host $separator -ForegroundColor Cyan

if ($UnlockMode -eq 'Detect')
{
    Write-Host "  Summary: $($allLockedFiles.Count) locked file(s) found. No action taken (Detect mode)." -ForegroundColor Gray
    exit 0
}

$confirmation = Read-Host "  Proceed with $UnlockMode for $($allLockedFiles.Count) file(s)? (y/n)"

if ($confirmation -ne 'y')
{
    Write-Host "  Cancelled." -ForegroundColor Yellow
    exit 0
}

if ($UnlockMode -eq 'KillProcess')
{
    $success = Invoke-UnlockProcess -LockedFiles $allLockedFiles
    if ($success)
    {
        Write-Host ""
        Write-Host "  Successfully terminated locking processes." -ForegroundColor Green
    }
}
elseif ($UnlockMode -eq 'ForceDelete')
{
    if (-not $BackupDir)
    {
        $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
        $BackupDir = Join-Path $env:TEMP "LockedFiles-Backup-$timestamp"
    }

    $success = Invoke-ForceDeleteLocked -LockedFiles $allLockedFiles -BackupPath $BackupDir
    if ($success)
    {
        Write-Host ""
        Write-Host "  Backup saved to: $BackupDir" -ForegroundColor Green
    }
}

Write-Host ""
Write-Host $separator -ForegroundColor Cyan
Write-Host ""