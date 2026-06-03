<#
.SYNOPSIS
    Restores User-scope environment variables from a JSON backup file.

.DESCRIPTION
    Reads a JSON backup produced by Backup-UserEnvVars.ps1 and restores
    all variables to User scope. Optionally wipes all current User env
    vars before restoring (full reset mode).

.PARAMETER BackupFile
    Path to the JSON backup file to restore from.

.PARAMETER WipeFirst
    If specified, deletes ALL current User-scope environment variables
    before restoring from the backup. Use with caution.
    Without this flag, the restore merges - existing vars are overwritten
    by backup values, but vars not in the backup are left untouched.

.EXAMPLE
    .\Restore-UserEnvVars.ps1 -BackupFile ".\env-backup-2026-04-11_14-30-00.json"
    Merges backup values into current User env vars.

.EXAMPLE
    .\Restore-UserEnvVars.ps1 -BackupFile ".\env-backup-2026-04-11_14-30-00.json" -WipeFirst
    Wipes all current User env vars, then restores from backup exactly.
#>

[CmdletBinding(SupportsShouldProcess)]
param (
    [Parameter(Mandatory = $true)]
    [string]$BackupFile,

    [Parameter(Mandatory = $false)]
    [switch]$WipeFirst
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$sep = "=" * 60

Write-Host ""
Write-Host $sep -ForegroundColor Cyan
Write-Host "  User Environment Variable Restore" -ForegroundColor Cyan
Write-Host $sep -ForegroundColor Cyan
Write-Host ""

# Validate backup file
if (-not (Test-Path $BackupFile))
{
    Write-Host "  ERROR: Backup file not found: $BackupFile" -ForegroundColor Red
    exit 1
}

# Load backup
$json   = [System.IO.File]::ReadAllText($BackupFile, [System.Text.Encoding]::UTF8)
$backup = $json | ConvertFrom-Json

# ConvertFrom-Json returns a PSCustomObject - convert to hashtable
$backupVars = @{}
$backup.PSObject.Properties | ForEach-Object {
    $backupVars[$_.Name] = $_.Value
}

Write-Host "  Backup file : $BackupFile" -ForegroundColor White
Write-Host "  Variables   : $($backupVars.Count)" -ForegroundColor White
Write-Host "  Wipe first  : $WipeFirst" -ForegroundColor White
Write-Host ""

# Optionally wipe current User env vars first
if ($WipeFirst)
{
    Write-Host "  Wiping current User environment variables..." -ForegroundColor Yellow
    $current = [Environment]::GetEnvironmentVariables([System.EnvironmentVariableTarget]::User)
    $wiped = 0
    foreach ($key in $current.Keys)
    {
        [Environment]::SetEnvironmentVariable($key, $null, [System.EnvironmentVariableTarget]::User)
        $wiped++
    }
    Write-Host "  Wiped $wiped variable(s)." -ForegroundColor Yellow
    Write-Host ""
}

# Restore from backup
$restored = 0
foreach ($key in ($backupVars.Keys | Sort-Object))
{
    $value = $backupVars[$key]
    [Environment]::SetEnvironmentVariable($key, $value, [System.EnvironmentVariableTarget]::User)
    Write-Host "  [SET] $key" -ForegroundColor Green
    $restored++
}

Write-Host ""
Write-Host "  Restored $restored variable(s)." -ForegroundColor Green
Write-Host "  Open a new terminal for changes to take effect." -ForegroundColor Yellow
Write-Host ""
Write-Host $sep -ForegroundColor Cyan
Write-Host ""
