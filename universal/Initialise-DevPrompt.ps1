function Initialize-DevPrompt 
{
    Import-Module PSReadLine

    Set-PSReadLineOption -PredictionSource HistoryAndPlugin
    Set-PSReadLineOption -PredictionViewStyle ListView
    Set-PSReadLineOption -Colors @{ InlinePrediction = '#7a7a7a' }
    Set-PSReadLineOption -EditMode Windows
    Set-PSReadLineOption -BellStyle None

    Set-PSReadLineKeyHandler -Key UpArrow   -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Tab       -Function MenuComplete

    Write-Host "Git-friendly prompt loaded! 🎨" -ForegroundColor Green
    Write-Host "Legend: "    -NoNewline -ForegroundColor DarkGray
    Write-Host "+ "          -NoNewline -ForegroundColor Green
    Write-Host "staged  "    -NoNewline -ForegroundColor DarkGray
    Write-Host "! "          -NoNewline -ForegroundColor Red
    Write-Host "modified  "  -NoNewline -ForegroundColor DarkGray
    Write-Host "? "          -NoNewline -ForegroundColor Magenta
    Write-Host "untracked"              -ForegroundColor DarkGray
}