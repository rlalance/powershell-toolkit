function Find-OnPath
{
    <#
    .SYNOPSIS
        Finds all matching executables on the current PATH, like 'where' but reliable.
    .EXAMPLE
        Find-OnPath java
        Find-OnPath mvn, java, javac
    #>
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [string[]] $Name
    )

    $separator = "=" * 60
    $extensions = @(".exe", ".cmd", ".bat", ".ps1", ".sh", "")

    process
    {
            foreach ($item in $Name)
        {
            Write-Host ""
            Write-Host $separator                          -ForegroundColor Cyan
            Write-Host "  Searching for: $item"           -ForegroundColor White
            Write-Host $separator                          -ForegroundColor Cyan

            $found = $false

            foreach ($dir in ($env:PATH -split ";") | Where-Object { $_ })
            {
                foreach ($ext in $extensions)
                {
                    $full = Join-Path $dir "$item$ext"
                    if (Test-Path $full -PathType Leaf)
                    {
                        $found = $true
                        $file  = Get-Item $full

                        # Resolve any symlinks
                        $target = $file.Target
                        $isLink = $null -ne $target

                        Write-Host "  FOUND    " -ForegroundColor Green   -NoNewline
                        Write-Host $full         -ForegroundColor White

                        Write-Host "  Version  " -ForegroundColor DarkGray -NoNewline
                        Write-Host $file.LastWriteTime.ToString("yyyy-MM-dd") -ForegroundColor DarkGray

                        if ($isLink)
                        {
                            Write-Host "  Symlink  " -ForegroundColor DarkYellow -NoNewline
                            Write-Host $target        -ForegroundColor DarkYellow
                        }
                    }
                }
            }

            if (-not $found)
            {
                Write-Host "  NOT FOUND on PATH" -ForegroundColor Red
            }

            Write-Host ""
        }
    }
}