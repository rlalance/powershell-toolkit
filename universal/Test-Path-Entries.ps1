function Test-PathEntries
{
    <#
    .SYNOPSIS
        Validates all entries in the current session PATH, reports missing directories,
        and shows whether each entry comes from User, Machine, or both scopes.

    .DESCRIPTION
        Splits $env:PATH on semicolons, checks each entry exists on disk,
        resolves which scope it belongs to (User / Machine / Both / Session),
        and prints a color-coded summary. Deduplicates before checking.

    .EXAMPLE
        Test-PathEntries

        Checks all PATH entries and prints:
        [OK]   [Machine] C:\Program Files\Git\bin
        [OK]   [User   ] C:\Program Files\MyTool\bin
        [OK]   [Both   ] C:\WINDOWS\system32
        [MISS] [Machine] C:\Program Files\SomeMissingTool\bin
        ----------------------------------------
        Checked 42 entries - 41 OK, 1 missing
    #>

    # Collect User and Machine PATH entries normalized for comparison
    $userEntries = @(
        ([Environment]::GetEnvironmentVariable("PATH", "User") -split ";" |
            Where-Object { $_ -ne "" } |
            ForEach-Object { $_.TrimEnd("\") })
    )
    $machineEntries = @(
        ([Environment]::GetEnvironmentVariable("PATH", "Machine") -split ";" |
            Where-Object { $_ -ne "" } |
            ForEach-Object { $_.TrimEnd("\") })
    )

    $entries = $env:PATH -split ";" |
        Where-Object { $_ -ne "" } |
        ForEach-Object { $_.TrimEnd("\") } |
        Select-Object -Unique

    $ok   = 0
    $miss = 0

    foreach ($entry in $entries)
    {
        $inUser    = $userEntries    | Where-Object { $_ -ieq $entry }
        $inMachine = $machineEntries | Where-Object { $_ -ieq $entry }

        $scope = if ($inUser -and $inMachine) { "Both   " }
                 elseif ($inUser)             { "User   " }
                 elseif ($inMachine)          { "Machine" }
                 else                         { "Session" }

        $scopeColor = switch ($scope.Trim())
        {
            "User"    { "Cyan" }
            "Machine" { "Magenta" }
            "Both"    { "Yellow" }
            default   { "DarkGray" }
        }

        if (Test-Path $entry)
        {
            Write-Host "  [OK]   " -ForegroundColor Green -NoNewline
            Write-Host "[$scope] " -ForegroundColor $scopeColor -NoNewline
            Write-Host $entry -ForegroundColor Green
            $ok++
        }
        else
        {
            Write-Host "  [MISS] " -ForegroundColor Red -NoNewline
            Write-Host "[$scope] " -ForegroundColor $scopeColor -NoNewline
            Write-Host $entry -ForegroundColor Red
            $miss++
        }
    }

    $sep = "-" * 40
    Write-Host ""
    Write-Host "  $sep" -ForegroundColor DarkGray
    Write-Host ("  Checked {0} entries - {1} OK, {2} missing" -f ($ok + $miss), $ok, $miss) -ForegroundColor $(if ($miss -gt 0) { "Yellow" } else { "Green" })
    Write-Host ""
    Write-Host "  Scope legend:" -ForegroundColor DarkGray
    Write-Host "    [User   ] " -ForegroundColor Cyan    -NoNewline
    Write-Host "- HKCU, remove with: Remove-PathEntry -Entry '...' -Scope User" -ForegroundColor DarkGray
    Write-Host "    [Machine] " -ForegroundColor Magenta -NoNewline
    Write-Host "- HKLM, remove with: Remove-PathEntry -Entry '...' -Scope Machine  (needs admin)" -ForegroundColor DarkGray
    Write-Host "    [Both   ] " -ForegroundColor Yellow  -NoNewline
    Write-Host "- present in both scopes" -ForegroundColor DarkGray
    Write-Host "    [Session] " -ForegroundColor DarkGray -NoNewline
    Write-Host "- added at runtime only, not persisted" -ForegroundColor DarkGray
    Write-Host ""
}
