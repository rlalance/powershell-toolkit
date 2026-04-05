function Send-Base64EncodedFileThroughClipboard
{
    <#
    .SYNOPSIS
        Reads a file, Base64-encodes it, and places the result on the clipboard.

    .PARAMETER Path
        Path to the file to encode and copy to the clipboard.

    .EXAMPLE
        Send-Base64EncodedFileThroughClipboard -Path "C:\temp\report.pdf"
        # Encodes report.pdf as Base64 and places the string on the clipboard.
    #>
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            HelpMessage = "Path to input file."
        )]
        [Alias("PSPath")]
        [ValidateNotNullOrEmpty()]
        [ValidateScript({ Test-Path $_ -PathType Leaf })]
        [string]
        $Path
    )

    process
    {
        try
        {
            $content = [System.IO.File]::ReadAllBytes($Path)
            [System.Convert]::ToBase64String($content) | Set-Clipboard
            Write-Verbose "File '$Path' encoded and copied to clipboard."
            $sizeKb = [math]::Round($content.Length / 1KB, 1)
            Write-Host "  Encoded $sizeKb KB - copied to clipboard." -ForegroundColor Green
        }
        catch
        {
            Write-Error "Failed to encode file '$Path': $_"
        }
    }
}
