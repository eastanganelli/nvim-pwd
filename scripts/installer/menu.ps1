# ModuleInstallers: FTXUI-like installer menu in pure PowerShell
# Loaded by Microsoft.PowerShell_profile.ps1

## Installer UI (pure PowerShell, FTXUI-like box)
function Get-InstallerItems {
   return @(
      [pscustomobject]@{ Name = "Oh My Posh";         Selected = $true;  Status = "pending"; Action = { Install-OhMyPosh } }
      [pscustomobject]@{ Name = "fzf";                Selected = $true;  Status = "pending"; Action = {
         Install-Package "fzf" @{ winget = "junegunn.fzf"; brew = "fzf"; "apt-get" = "fzf"; dnf = "fzf"; pacman = "fzf"; zypper = "fzf"; apk = "fzf" } } }
      [pscustomobject]@{ Name = "lazygit";            Selected = $true;  Status = "pending"; Action = {
         Install-Package "lazygit" @{ winget = "JesseDuffield.lazygit"; brew = "lazygit"; pacman = "lazygit"; apk = "lazygit" } { Install-LazygitFromRelease } } }
      [pscustomobject]@{ Name = "Nerd Font 3270";     Selected = $true;  Status = "pending"; Action = { Install-NerdFont } }
      [pscustomobject]@{ Name = "PowerShell modules"; Selected = $true;  Status = "pending"; Action = { Install-ProfileModules } }
      [pscustomobject]@{ Name = "Neovim";             Selected = $false; Status = "pending"; Action = {
         Install-Package "Neovim" @{ winget = "Neovim.Neovim"; brew = "neovim"; "apt-get" = "neovim"; dnf = "neovim"; pacman = "neovim"; zypper = "neovim"; apk = "neovim" } } }
      [pscustomobject]@{ Name = "llama.cpp";          Selected = $false; Status = "pending"; Action = {
         Install-Package "llama.cpp" @{ winget = "ggml.llamacpp"; brew = "llama.cpp" } } }
   )
}

function Get-InstallerGlyphs ([bool] $Unicode) {
   if ($Unicode) {
      return @{
         TL = [string][char]0x256D; TR = [string][char]0x256E; BL = [string][char]0x2570; BR = [string][char]0x256F
         H  = [string][char]0x2500; V  = [string][char]0x2502; LT = [string][char]0x251C; RT = [string][char]0x2524
         Ptr = [string][char]0x203A; Dot = [string][char]0x00B7
         On = "[x]"; Off = "[ ]"
         Ok = [string][char]0x2713; Fail = [string][char]0x2717; Run = [string][char]0x2026; Wait = [string][char]0x00B7; Skip = "-"
         Keys = "$([char]0x2191)$([char]0x2193) move"
      }
   }
   return @{
      TL = "+"; TR = "+"; BL = "+"; BR = "+"; H = "-"; V = "|"; LT = "+"; RT = "+"
      Ptr = ">"; Dot = "-"
      On = "[x]"; Off = "[ ]"
      Ok = "v"; Fail = "x"; Run = "~"; Wait = "."; Skip = "-"
      Keys = "j/k move"
   }
}

function Get-InstallerOsLabel {
   if ($IsWindows) { return "Windows (winget)" }
   if ($IsMacOS)   { return "macOS (brew)" }
   $pm = Get-LinuxPackageManager
   if ($pm) { return "Linux ($pm)" }
   if (Test-CommandExists "brew") { return "Linux (brew)" }
   return "Linux"
}

function Invoke-InstallerItem ($Item, [string] $Log) {
   "===== $($Item.Name) =====" | Out-File -FilePath $Log -Append
   $global:LASTEXITCODE = 0
   try {
      & $Item.Action *>> $Log
      if ($global:LASTEXITCODE -ne 0) {
         "exit code $global:LASTEXITCODE" | Out-File -FilePath $Log -Append
         return $false
      }
      return $true
   }
   catch {
      $_ | Out-String | Out-File -FilePath $Log -Append
      return $false
   }
   finally {
      Update-SessionPath
   }
}

## Installers
# Usage: ModuleInstallers        interactive menu
#        ModuleInstallers -All   install the default selection without the menu
function ModuleInstallers {
   param([switch] $All)

   $items = Get-InstallerItems
   $log = Join-Path ([System.IO.Path]::GetTempPath()) "nvim-pwd-install.log"
   "nvim-pwd installer $(Get-Date -Format s)" | Out-File -FilePath $log

   # Cache sudo credentials up front: the password prompt would break the box layout
   if ($IsLinux -and (Get-LinuxPackageManager) -and -not (Test-IsRoot) -and (Test-CommandExists "sudo")) {
      Write-Host "sudo is needed for the package manager." -ForegroundColor Yellow
      sudo -v
      if ($LASTEXITCODE -ne 0) { Write-Warning "sudo failed, aborting."; return }
   }

   $interactive = -not $All -and -not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected

   # Plain mode: CI, pipes, or -All
   if (-not $interactive) {
      foreach ($item in ($items | Where-Object Selected)) {
         Write-Host "... $($item.Name)" -ForegroundColor Cyan
         if (Invoke-InstallerItem $item $log) { Write-Host "[ok]   $($item.Name)" -ForegroundColor Green }
         else                                  { Write-Host "[fail] $($item.Name)" -ForegroundColor Red }
      }
      Write-Host "Log: $log"
      Write-Host "Reload the profile with: . `$PROFILE"
      return
   }

   # Unicode box only where the terminal handles it (not the legacy Windows console)
   $oldEncoding = [Console]::OutputEncoding
   $unicode = (-not $IsWindows) -or $env:WT_SESSION -or $env:TERM_PROGRAM
   if ($unicode) { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 }
   $G = Get-InstallerGlyphs $unicode
   $W = 52                     # inner width of the box
   $osLabel = Get-InstallerOsLabel
   $height = $items.Count + 4  # top rule + items + separator + footer + bottom rule

   function Write-Rule ([string] $Left, [string] $Right, [string] $Label = "") {
      $text = if ($Label) { " $Label " } else { "" }
      Write-Host ($Left + $G.H) -NoNewline -ForegroundColor DarkGray
      Write-Host $text -NoNewline -ForegroundColor Cyan
      Write-Host (($G.H * [Math]::Max(0, $W - 1 - $text.Length)) + $Right) -ForegroundColor DarkGray
   }

   # $Segments: text, color, text, color, ...
   function Write-Row ([object[]] $Segments) {
      Write-Host $G.V -NoNewline -ForegroundColor DarkGray
      $len = 0
      for ($i = 0; $i -lt $Segments.Count; $i += 2) {
         $text = [string] $Segments[$i]
         if ($len + $text.Length -gt $W) { $text = $text.Substring(0, [Math]::Max(0, $W - $len)) }
         Write-Host $text -NoNewline -ForegroundColor $Segments[$i + 1]
         $len += $text.Length
      }
      Write-Host (" " * [Math]::Max(0, $W - $len)) -NoNewline
      Write-Host $G.V -ForegroundColor DarkGray
   }

   function Show-Box ([string] $Phase, [int] $Index, [string] $Footer) {
      [Console]::SetCursorPosition(0, $script:InstallerTop)
      Write-Rule $G.TL $G.TR "nvim-pwd installer $($G.Dot) $osLabel"
      for ($i = 0; $i -lt $items.Count; $i++) {
         $item = $items[$i]
         if ($Phase -eq "select") {
            $current = $i -eq $Index
            $ptr = if ($current) { $G.Ptr } else { " " }
            $box = if ($item.Selected) { $G.On } else { $G.Off }
            $boxColor = if ($item.Selected) { "Green" } else { "DarkGray" }
            $nameColor = if ($current) { "White" } else { "Gray" }
            Write-Row @(" $ptr ", "Cyan", $box, $boxColor, " $($item.Name)", $nameColor)
         }
         else {
            $glyph, $color, $label = switch ($item.Status) {
               "running" { $G.Run,  "Yellow",   "installing" }
               "ok"      { $G.Ok,   "Green",    "ok" }
               "fail"    { $G.Fail, "Red",      "failed" }
               "skipped" { $G.Skip, "DarkGray", "skipped" }
               default   { $G.Wait, "DarkGray", "waiting" }
            }
            Write-Row @("  ", "Gray", $glyph, $color, " $($item.Name.PadRight(32))", "Gray", $label, $color)
         }
      }
      Write-Rule $G.LT $G.RT
      Write-Row @("  $Footer", "DarkGray")
      Write-Rule $G.BL $G.BR
   }

   try {
      try { [Console]::CursorVisible = $false } catch { }

      # Reserve space (+1 for the newline after the bottom rule) so the box does not scroll while redrawing
      for ($i = 0; $i -le $height; $i++) { Write-Host "" }
      $script:InstallerTop = [Math]::Max(0, [Console]::CursorTop - $height - 1)

      # Selection phase
      $index = 0
      $done = $false
      $cancel = $false
      $footer = "$($G.Keys)  Space toggle  a all  Enter go  q quit"
      while (-not $done) {
         Show-Box "select" $index $footer
         $key = [Console]::ReadKey($true)
         switch ($key.Key) {
            "UpArrow"   { $index = ($index - 1 + $items.Count) % $items.Count }
            "DownArrow" { $index = ($index + 1) % $items.Count }
            "Spacebar"  { $items[$index].Selected = -not $items[$index].Selected }
            "Enter"     { $done = $true }
            "Escape"    { $done = $true; $cancel = $true }
         }
         switch ($key.KeyChar) {
            "k" { $index = ($index - 1 + $items.Count) % $items.Count }
            "j" { $index = ($index + 1) % $items.Count }
            "a" {
               $all = -not ($items | Where-Object { -not $_.Selected })
               foreach ($item in $items) { $item.Selected = -not $all }
            }
            "q" { $done = $true; $cancel = $true }
         }
      }

      if ($cancel) {
         [Console]::SetCursorPosition(0, $script:InstallerTop + $height)
         Write-Host "Cancelled." -ForegroundColor Yellow
         return
      }

      # Install phase
      foreach ($item in $items) { if (-not $item.Selected) { $item.Status = "skipped" } }
      $logFooter = "log: $log"
      foreach ($item in ($items | Where-Object Selected)) {
         $item.Status = "running"
         Show-Box "install" 0 $logFooter
         $item.Status = if (Invoke-InstallerItem $item $log) { "ok" } else { "fail" }
      }

      $ok = @($items | Where-Object Status -eq "ok").Count
      $fail = @($items | Where-Object Status -eq "fail").Count
      Show-Box "install" 0 "Done: $ok ok, $fail failed"

      [Console]::SetCursorPosition(0, $script:InstallerTop + $height)
      if ($fail -gt 0) { Write-Host "Some installs failed. Log: $log" -ForegroundColor Red }
      Write-Host "Reload the profile with: . `$PROFILE" -ForegroundColor Cyan
   }
   finally {
      try { [Console]::CursorVisible = $true } catch { }
      [Console]::OutputEncoding = $oldEncoding
   }
}
