function Get-PathSummary
{
    <#
    .SYNOPSIS
        Displays User and Machine PATH variables in a readable, decorated format.

    .EXAMPLE
        Get-PathSummary
        # Displays Machine and User PATH entries, one per line, with entry counts.
    #>

    $separator = "=" * 60

    $machinePaths = ([Environment]::GetEnvironmentVariable("Path", "Machine")) -split ';' |
        Where-Object { $_ }

    $userPaths = ([Environment]::GetEnvironmentVariable("Path", "User")) -split ';' |
        Where-Object { $_ }

    Write-Host ""
    Write-Host $separator                                          -ForegroundColor Cyan
    Write-Host "  PATH SUMMARY"                                    -ForegroundColor White
    Write-Host "  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"      -ForegroundColor DarkGray
    Write-Host $separator                                          -ForegroundColor Cyan

    Write-Host ""
    Write-Host "  [ Machine ] ($($machinePaths.Count) entries)"   -ForegroundColor DarkCyan
    Write-Host "  $("-" * 40)"                                     -ForegroundColor DarkGray
    foreach ($entry in $machinePaths)
    {
        $exists = Test-Path $entry -ErrorAction SilentlyContinue
        $color  = if ($exists) { "Gray" } else { "DarkRed" }
        Write-Host "  $entry" -ForegroundColor $color
    }

    Write-Host ""
    Write-Host "  [ User ] ($($userPaths.Count) entries)"         -ForegroundColor DarkGreen
    Write-Host "  $("-" * 40)"                                     -ForegroundColor DarkGray
    foreach ($entry in $userPaths)
    {
        $exists = Test-Path $entry -ErrorAction SilentlyContinue
        $color  = if ($exists) { "Gray" } else { "DarkRed" }
        Write-Host "  $entry" -ForegroundColor $color
    }

    Write-Host ""
    Write-Host $separator -ForegroundColor Cyan
    Write-Host ""
}