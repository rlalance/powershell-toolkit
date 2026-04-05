function Add-ToPath 
{
    <#
    .SYNOPSIS
        Permanently appends a directory to the User or Machine PATH variable.

    .EXAMPLE
        Add-ToPath -NewPath "C:\Tools\scripts" -Scope User

    #>
    param (
        [Parameter(Mandatory=$true)]
        [string]$NewPath,

        [ValidateSet("User", "Machine")]
        [string]$Scope = "User"
    )

    $CurrentPath = [Environment]::GetEnvironmentVariable("Path", $Scope)

    if ($CurrentPath -split ';' -contains $NewPath) 
    {
        Write-Host "Path '$NewPath' is already in your $Scope environment." -ForegroundColor Yellow
    } 
    else 
    {
        $UpdatedPath = "$CurrentPath;$NewPath"
        [Environment]::SetEnvironmentVariable("Path", $UpdatedPath, $Scope)
        Write-Host "Successfully added '$NewPath' to $Scope Path." -ForegroundColor Green
        Write-Host "Note: Restart your terminal to see changes." -ForegroundColor Cyan
    }
}
