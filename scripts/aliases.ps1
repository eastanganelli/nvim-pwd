# Aliases
# Loaded by Microsoft.PowerShell_profile.ps1

## Alias (Optional)
Set-Alias g git
Set-Alias ll Get-ChildItem
if ($IsWindows -and -not (Test-CommandExists "grep")) {
   Set-Alias grep findstr
}
Set-Alias -Name clr -Value Cleaning
