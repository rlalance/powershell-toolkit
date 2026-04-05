function Receive-Base64EncodedFileThroughClipboard
{
    <#
    .SYNOPSIS
        Reads a Base64-encoded string from the clipboard and writes it to a file.

    .PARAMETER Path
        Path to the output file to write the decoded content to.

    .EXAMPLE
        Receive-Base64EncodedFileThroughClipboard -Path "C:\temp\output.pdf"
        # Decodes the clipboard content and writes it to output.pdf.
    #>
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0,
            ValueFromPipeline = $true,
            ValueFromPipelineByPropertyName = $true,
            HelpMessage = "Path to output file."
        )]
        [Alias("PSPath")]
        [ValidateNotNullOrEmpty()]
        [string]
        $Path
    )

    process
    {
        try
        {
            $base64 = Get-Clipboard
            if ([string]::IsNullOrWhiteSpace($base64))
            {
                Write-Error "Clipboard is empty or does not contain text."
                return
            }

            if (Test-Path $Path)
            {
                Write-Warning "File '$Path' already exists and will be overwritten."
            }

            $bytes = [System.Convert]::FromBase64String($base64)
            [System.IO.File]::WriteAllBytes($Path, $bytes)

            $sizeKb = [math]::Round($bytes.Length / 1KB, 1)
            Write-Host "  Decoded $sizeKb KB - written to '$Path'." -ForegroundColor Green
        }
        catch
        {
            Write-Error "Failed to decode clipboard content to '$Path': $_"
        }
    }
}