function Set-WallpaperSolidColor
{
    <#
    .SYNOPSIS
        Sets the Windows desktop background to a solid color by generating
        a single-pixel BMP and applying it as the wallpaper.

    .PARAMETER Color
        A standard .NET color name (e.g., "Black", "Navy", "DimGray").
        Defaults to "Black" if not specified.

    .PARAMETER ListColors
        Lists all available .NET color names and their RGB values, then exits.

    .EXAMPLE
        Set-WallpaperSolidColor -Color "Navy"
        # Generates a navy BMP and sets it as the stretched desktop wallpaper.

    .EXAMPLE
        Set-WallpaperSolidColor -ListColors
        # Prints all available color names and their RGB values.
    #>
    param (
        [string] $Color = "Black",
        [switch] $ListColors
    )

    Add-Type -AssemblyName System.Drawing

    if ($ListColors)
    {
        Write-Host ("=" * 60) -ForegroundColor Cyan
        Write-Host "  Available .NET Color Names" -ForegroundColor Cyan
        Write-Host ("=" * 60) -ForegroundColor Cyan

        [System.Drawing.Color] | Get-Member -Static -MemberType Property |
            Where-Object { $_.Name -notin @("Transparent") } |
            ForEach-Object {
                $c = [System.Drawing.Color]::($_.Name)
                Write-Host ("{0,-20} R={1,3}  G={2,3}  B={3,3}" -f $_.Name, $c.R, $c.G, $c.B)
            }

        Write-Host ("=" * 60) -ForegroundColor Cyan
        return
    }

    $resolved = [System.Drawing.Color]::FromName($Color)

    if (-not $resolved.IsKnownColor -and $resolved.A -eq 0)
    {
        Write-Error "Unknown color name: '$Color'. Use -ListColors to see all valid names."
        return
    }

    # Generate a 1x1 BMP filled with the target color
    $bmpPath = "$env:APPDATA\solid-wallpaper.bmp"
    $bitmap = New-Object System.Drawing.Bitmap(1, 1)
    $bitmap.SetPixel(0, 0, $resolved)
    $bitmap.Save($bmpPath, [System.Drawing.Imaging.ImageFormat]::Bmp)
    $bitmap.Dispose()

    # WallpaperStyle 2 = Stretch (fills screen from a 1x1 pixel cleanly)
    Set-ItemProperty `
        -Path "HKCU:\Control Panel\Desktop" `
        -Name WallPaper `
        -Value $bmpPath

    Set-ItemProperty `
        -Path "HKCU:\Control Panel\Desktop" `
        -Name WallpaperStyle `
        -Value "2"

    Set-ItemProperty `
        -Path "HKCU:\Control Panel\Desktop" `
        -Name TileWallpaper `
        -Value "0"

    # Apply immediately without requiring logoff
    $signature = @"
[DllImport("user32.dll", CharSet = CharSet.Auto)]
public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
"@
    $type = Add-Type `
        -MemberDefinition $signature `
        -Name "WinAPI" `
        -Namespace "Win32" `
        -PassThru

    # SPI_SETDESKWALLPAPER = 0x0014, SPIF_UPDATEINIFILE | SPIF_SENDCHANGE = 0x03
    $type::SystemParametersInfo(0x0014, 0, $bmpPath, 0x03)

    $rgb = "$($resolved.R) $($resolved.G) $($resolved.B)"
    Write-Host "Desktop background set to solid $Color ($rgb)." -ForegroundColor Green
}