<#
.SYNOPSIS
    Backs up all User-scope environment variables to a JSON file.

.DESCRIPTION
    Reads all environment variables from User scope and writes them
    to a timestamped JSON file for later restoration.

.PARAMETER OutputPath
    Path to the folder where the backup file will be written.
    Defaults to the current directory.

.EXAMPLE
    .\Backup-UserEnvVars.ps1
    Backs up User env vars to .\env-backup-2026-04-11_14-30-00.json

.EXAMPLE
    .\Backup-UserEnvVars.ps1 -OutputPath "C:\tmp"
    Backs up User env vars to C:\tmp\env-backup-2026-04-11_14-30-00.json
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [string]$OutputPath = "."
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$sep = "=" * 60

Write-Host ""
Write-Host $sep -ForegroundColor Cyan
Write-Host "  User Environment Variable Backup" -ForegroundColor Cyan
Write-Host $sep -ForegroundColor Cyan

# Collect all User-scope env vars
$vars = [Environment]::GetEnvironmentVariables([System.EnvironmentVariableTarget]::User)

$backup = [ordered]@{}
foreach ($key in ($vars.Keys | Sort-Object))
{
    $backup[$key] = $vars[$key]
}

# Build output file path
$timestamp  = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
$fileName   = "env-backup-$timestamp.json"
$outputFile = Join-Path (Resolve-Path $OutputPath) $fileName

# Serialize to JSON
$json = $backup | ConvertTo-Json -Depth 2
[System.IO.File]::WriteAllText($outputFile, $json, [System.Text.Encoding]::UTF8)

Write-Host ""
Write-Host "  Backed up $($backup.Count) variable(s)" -ForegroundColor Green
Write-Host "  Output file: $outputFile" -ForegroundColor White
Write-Host ""
Write-Host $sep -ForegroundColor Cyan
Write-Host ""
