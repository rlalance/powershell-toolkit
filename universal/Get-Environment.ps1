function Get-Environment
{
    <#
    .SYNOPSIS
        Displays key development environment variables in a readable, decorated format.

    .EXAMPLE
        Get-Environment
        # Displays all tracked environment variables grouped by category (Java, Build, Tools, System).
    #>

    $vars = @(
        @{ Name = "JAVA_HOME"; Category = "Java" },
        @{ Name = "JDK_8";     Category = "Java" },
        @{ Name = "JDK_11";    Category = "Java" },
        @{ Name = "JDK_17";    Category = "Java" },
        @{ Name = "MAVEN_HOME";    Category = "Build" },
        @{ Name = "MAVEN_OPTS";    Category = "Build" },
        @{ Name = "M2_HOME";       Category = "Build" },
        @{ Name = "M2";            Category = "Build" },
        @{ Name = "GIT_HOME";   Category = "Tools" },
        @{ Name = "USERPROFILE";Category = "System" },
        @{ Name = "COMPUTERNAME"; Category = "System" },
        @{ Name = "OS";         Category = "System" },
        @{ Name = "PROCESSOR_ARCHITECTURE"; Category = "System" }
    )

    $categoryColors = @{
        "Java"   = "DarkCyan"
        "Build"  = "DarkYellow"
        "Tools"  = "DarkMagenta"
        "System" = "DarkGray"
    }

    $separator = "=" * 60

    Write-Host ""
    Write-Host $separator                        -ForegroundColor Cyan
    Write-Host "  DEVELOPMENT ENVIRONMENT SUMMARY"  -ForegroundColor White
    Write-Host "  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"  -ForegroundColor DarkGray
    Write-Host $separator                        -ForegroundColor Cyan

    $currentCategory = ""

    foreach ($var in $vars)
    {
        if ($var.Category -ne $currentCategory)
        {
            $currentCategory = $var.Category
            $color = $categoryColors[$currentCategory]
            Write-Host ""
            Write-Host "  [ $currentCategory ]" -ForegroundColor $color
            Write-Host "  $("-" * 40)"          -ForegroundColor DarkGray
        }

        $userVal    = [Environment]::GetEnvironmentVariable($var.Name, "User")
        $machineVal = [Environment]::GetEnvironmentVariable($var.Name, "Machine")
        $resolved   = if ($userVal) { $userVal } elseif ($machineVal) { $machineVal } else { $null }

        $label = "  {0,-30}" -f ($var.Name + ":")

        if ($resolved)
        {
            $scope = if ($userVal) { "[User]" } else { "[Machine]" }
            Write-Host $label                -ForegroundColor Gray       -NoNewline
            Write-Host "$resolved "          -ForegroundColor Green      -NoNewline
            Write-Host $scope                -ForegroundColor DarkGray

            # Warn if path doesn't exist
            if (-not (Test-Path $resolved -ErrorAction SilentlyContinue))
            {
                Write-Host ("  {0,-30}" -f "") -NoNewline
                Write-Host "  ^^^ PATH DOES NOT EXIST" -ForegroundColor Red
            }
        }
        else
        {
            Write-Host $label                -ForegroundColor Gray       -NoNewline
            Write-Host "NOT SET"             -ForegroundColor DarkRed
        }
    }

    Write-Host ""
    Write-Host $separator -ForegroundColor Cyan
    Write-Host ""
}
