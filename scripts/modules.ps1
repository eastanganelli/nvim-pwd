# PowerShell module imports (PSReadLine, Terminal-Icons, PSFzf)
# Loaded by Microsoft.PowerShell_profile.ps1

## Imports
# Import-Module with SilentlyContinue is faster at startup than Get-Module -ListAvailable
Import-Module PSReadLine -ErrorAction SilentlyContinue
$psReadLine = Get-Module PSReadLine
# -PredictionSource needs PSReadLine 2.1+ (Windows PowerShell 5.1 ships 2.0)
if ($psReadLine -and $psReadLine.Version -ge [version]"2.1.0") {
   Set-PSReadLineOption -PredictionSource History
}
Import-Module Terminal-Icons -ErrorAction SilentlyContinue
# PSFzf: Ctrl+T fuzzy file search, Ctrl+R fuzzy history (needs the fzf binary)
if (Test-CommandExists "fzf") {
   Import-Module PSFzf -ErrorAction SilentlyContinue
   if (Get-Module PSFzf) {
      Set-PsFzfOption -PSReadlineChordProvider "Ctrl+t" -PSReadlineChordReverseHistory "Ctrl+r"
   }
}
