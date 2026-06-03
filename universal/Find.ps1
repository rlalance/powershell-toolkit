<#
.SYNOPSIS
    Searches for files and directories by name pattern.

.DESCRIPTION
    Find is a filesystem search utility that locates items by name using regex
    or wildcard patterns. Supports recursive search, type filtering, extension
    filtering, size constraints, and colour-highlighted output.

.PARAMETER Pattern
    The pattern to match against item names. Interpreted as a regex by default.
    Use -SimpleMatch to treat it as a plain wildcard (*/?).

.PARAMETER Path
    The root directory to search. Defaults to the current directory.

.PARAMETER NoRecurse
    Restricts search to the top-level directory only (no subdirectory traversal).

.PARAMETER IncludeDirectories
    Includes directories in results alongside files. By default, only files are returned.

.PARAMETER DirectoriesOnly
    Returns only directories. Mutually exclusive with the default files-only behaviour.

.PARAMETER Extension
    Filters results to files with a specific extension, e.g. ".cs" or ".java".
    Ignored when -DirectoriesOnly is set.

.PARAMETER MinSize
    Minimum file size in bytes. Files smaller than this are excluded.

.PARAMETER MaxSize
    Maximum file size in bytes. Files larger than this are excluded.

.PARAMETER SimpleMatch
    Treats Pattern as a wildcard (uses -like) instead of a regex (uses -match).

.PARAMETER NoColor
    Disables coloured output. Useful when piping results to other commands.

.EXAMPLE
    Find ".*\.java$"
    Finds all .java files under the current directory.

.EXAMPLE
    Find "Service" C:\Projects -Extension ".cs"
    Finds all .cs files whose name contains "Service" under C:\Projects.

.EXAMPLE
    Find "Test" -DirectoriesOnly
    Finds all directories whose name contains "Test".

.EXAMPLE
    Find "config" -NoRecurse -NoColor | Select-Object FullName
    Finds config files in the current directory only, with output suitable for piping.

.EXAMPLE
    Find ".*" -MinSize 1MB -MaxSize 10MB
    Finds all files between 1 MB and 10 MB.

.EXAMPLE
    Find "^readme" -SimpleMatch
    Finds files starting with "readme" using a plain wildcard instead of regex.
    Equivalent to: Where-Object { $_.Name -like "readme*" }

.EXAMPLE
    Find ".*" -Extension ".log" -MinSize 100MB
    Finds large log files (over 100 MB) anywhere under the current directory.
    Useful for tracking down disk hogs before a cleanup.

.EXAMPLE
    Find ".*\.cs$" C:\Projects -NoColor | Select-Object FullName | Export-Csv files.csv -NoTypeInformation
    Exports the full path of every .cs file to a CSV. -NoColor ensures clean
    object output rather than formatted console text.

.EXAMPLE
    Find ".*\.java$" -NoColor | ForEach-Object { git -C $_.DirectoryName log -1 --format="%ar" -- $_.Name }
    Finds all Java files and prints the last git commit time for each.

.EXAMPLE
    Find "appsettings" -Extension ".json" -NoRecurse
    Finds appsettings JSON files in the current directory only — handy when you
    want the root-level config and not environment overrides in subdirectories.

.EXAMPLE
    Find ".*Test.*|.*Spec.*"
    Finds files whose name contains either "Test" or "Spec" using regex alternation.
    Matches: CustomerServiceTest.java, OrderSpec.cs, IntegrationTestBase.java

.EXAMPLE
    Find "^(?!.*(bin|obj|node_modules)).*\.cs$" C:\Projects
    Uses a negative lookahead to find .cs files while excluding build artifact
    directories. Note: Get-ChildItem still traverses those directories; this
    only filters the matched names.

.EXAMPLE
    Find ".*" -DirectoriesOnly | Where-Object { (Get-ChildItem $_.FullName -File).Count -eq 0 }
    Finds all empty directories. Combines Find with a secondary filter on
    child item count.

.EXAMPLE
    Find ".*\.cs$" -NoColor | Select-Object -ExpandProperty FullName | Set-Clipboard
    Copies the full path of every .cs file to the clipboard. Useful for
    pasting a file list into a document or ticket.

.EXAMPLE
    Find ".*" -Extension ".cs" -NoColor |
        Group-Object DirectoryName |
        Sort-Object Count -Descending |
        Select-Object Count, Name -First 10
    Lists the 10 directories with the most .cs files — useful for spotting
    bloated packages in a large codebase.

.EXAMPLE
    Find ".*" -Extension ".cs" -NoColor | Measure-Object Length -Sum -Average -Maximum
    Reports total, average, and largest file size across all .cs files.

.EXAMPLE
    Find ".*" C:\Projects\MyApp -MinSize 1KB -MaxSize 10KB -Extension ".json"
    Finds mid-sized JSON files — avoids both tiny placeholder files and large
    generated files like lock files or bundled schemas.

.EXAMPLE
    Find ".*\.java$" -NoColor | Where-Object { (Get-Content $_.FullName | Measure-Object -Line).Lines -gt 500 }
    Finds Java files exceeding 500 lines. A quick smell-check for classes that
    may need decomposition.

.EXAMPLE
    Find "migration" -Extension ".sql" -NoColor | Sort-Object Name
    Finds SQL migration scripts and sorts them by name. Useful when migration
    filenames are prefixed with a timestamp or version number.
#>
function Find
{
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0, HelpMessage = "Regex or wildcard pattern to match against item names")]
        [string]$Pattern,

        [Parameter(Position = 1, HelpMessage = "Root path to search. Defaults to current directory.")]
        [string]$Path = ".",

        [switch]$NoRecurse,
        [switch]$IncludeDirectories,
        [switch]$DirectoriesOnly,

        [Parameter(HelpMessage = "Filter by file extension, e.g. '.cs'")]
        [string]$Extension,

        [Parameter(HelpMessage = "Minimum file size in bytes")]
        [long]$MinSize = -1,

        [Parameter(HelpMessage = "Maximum file size in bytes")]
        [long]$MaxSize = -1,

        [switch]$SimpleMatch,
        [switch]$NoColor
    )

    # ── Validate path ──────────────────────────────────────────────────────────
    if (-not (Test-Path -Path $Path))
    {
        Write-Error "Path not found: $Path"
        return
    }

    # ── Collect items with spinner ─────────────────────────────────────────────
    $frames = '⠋','⠙','⠹','⠸','⠼','⠴','⠦','⠧','⠇','⠏'
    $frameIndex = 0

    $gciParams = @{
        Path        = $Path
        Recurse     = -not $NoRecurse
        ErrorAction = "SilentlyContinue"
    }

    [Console]::CursorVisible = $false

    $items = Get-ChildItem @gciParams | ForEach-Object {
        if (-not $NoColor)
        {
            Write-Host "`r$($frames[$frameIndex % $frames.Length]) Scanning..." -NoNewline -ForegroundColor DarkGray
            $frameIndex++
        }
        $_
    }

    if (-not $NoColor)
    {
        Write-Host "`r                        `r" -NoNewline  # clear spinner line
    }

    [Console]::CursorVisible = $true

    # ── Type filter ────────────────────────────────────────────────────────────
    if ($DirectoriesOnly)
    {
        $items = $items | Where-Object { $_.PSIsContainer }
    }
    elseif (-not $IncludeDirectories)
    {
        $items = $items | Where-Object { -not $_.PSIsContainer }
    }

    # ── Pattern filter ─────────────────────────────────────────────────────────
    $items = if ($SimpleMatch)
    {
        $items | Where-Object { $_.Name -like $Pattern }
    }
    else
    {
        $items | Where-Object { $_.Name -match $Pattern }
    }

    # ── Extension filter ───────────────────────────────────────────────────────
    if ($Extension)
    {
        $ext = if ($Extension.StartsWith(".")) { $Extension } else { ".$Extension" }
        $items = $items | Where-Object { $_.Extension -eq $ext }
    }

    # ── Size filters (files only) ──────────────────────────────────────────────
    if ($MinSize -ge 0)
    {
        $items = $items | Where-Object { $_.PSIsContainer -or $_.Length -ge $MinSize }
    }
    if ($MaxSize -ge 0)
    {
        $items = $items | Where-Object { $_.PSIsContainer -or $_.Length -le $MaxSize }
    }

    # ── Collect results for summary ────────────────────────────────────────────
    $results = @($items)

    if ($results.Count -eq 0)
    {
        if (-not $NoColor)
        {
            Write-Host "No matches found for " -NoNewline -ForegroundColor DarkGray
            Write-Host "'$Pattern'" -ForegroundColor Yellow
        }
        return
    }

    # ── Output ─────────────────────────────────────────────────────────────────
    foreach ($item in $results)
    {
        if ($NoColor)
        {
            Write-Output $item
            continue
        }

        $isDir     = $item.PSIsContainer
        $directory = $item.DirectoryName ?? $item.Parent.FullName
        $name      = $item.Name

        # Highlight the matched portion of the name
        $highlighted = if (-not $SimpleMatch -and $name -match $Pattern)
        {
            $name -replace "($Pattern)", "`e[1;93m`$1`e[0m"
        }
        else
        {
            $name
        }

        Write-Host $directory -NoNewline -ForegroundColor DarkGray
        Write-Host "\" -NoNewline -ForegroundColor DarkGray

        if ($isDir)
        {
            Write-Host $highlighted -ForegroundColor Cyan
        }
        else
        {
            Write-Host $highlighted -ForegroundColor Green
        }
    }

    # ── Summary line ───────────────────────────────────────────────────────────
    if (-not $NoColor)
    {
        $fileCount = ($results | Where-Object { -not $_.PSIsContainer }).Count
        $dirCount  = ($results | Where-Object { $_.PSIsContainer }).Count

        Write-Host ""
        Write-Host "  Found " -NoNewline -ForegroundColor DarkGray

        if ($fileCount -gt 0)
        {
            Write-Host "$fileCount file$(if ($fileCount -ne 1) {'s'})" -NoNewline -ForegroundColor Green
        }
        if ($fileCount -gt 0 -and $dirCount -gt 0)
        {
            Write-Host ", " -NoNewline -ForegroundColor DarkGray
        }
        if ($dirCount -gt 0)
        {
            Write-Host "$dirCount director$(if ($dirCount -ne 1) {'ies'} else {'y'})" -NoNewline -ForegroundColor Cyan
        }

        Write-Host ""
    }
    else
    {
        Write-Output $results
    }
}