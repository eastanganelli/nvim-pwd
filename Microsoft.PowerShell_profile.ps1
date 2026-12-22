## Platform detection (Windows PowerShell 5.1 has no $IsWindows/$IsLinux/$IsMacOS)
if ($PSVersionTable.PSVersion.Major -lt 6) {
   $IsWindows = $true
   $IsLinux   = $false
   $IsMacOS   = $false
}

## Variables
$DEV = $Env:WINAPPS
$DEPTHAI = $Env:DEPTHAI
$MODEL_REPO = "zelk12/Caveman_gemma-4-E2B_checkpoint-5550-Q6_K-GGUF"
$MODEL_FILE = "caveman_gemma-4-e2b_checkpoint-5550-q6_k.gguf"
$OMP_THEME = "https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/refs/heads/main/themes/1_shell.omp.json"
## $PYTHON = $Env:PYTHON

## Helpers
function Test-CommandExists ([string] $Name) {
   return [bool](Get-Command -Name $Name -ErrorAction SilentlyContinue)
}

function Update-SessionPath {
   if ($IsWindows) {
      $machine = [Environment]::GetEnvironmentVariable("Path", "Machine")
      $user    = [Environment]::GetEnvironmentVariable("Path", "User")
      $env:Path = "$machine;$user"
   }
   else {
      foreach ($dir in @("$HOME/.local/bin", "$HOME/bin", "/opt/homebrew/bin", "/usr/local/bin", "/home/linuxbrew/.linuxbrew/bin")) {
         if ((Test-Path $dir) -and (($env:PATH -split ':') -notcontains $dir)) {
            $env:PATH = "${dir}:$env:PATH"
         }
      }
   }
}

function Get-LinuxPackageManager {
   foreach ($pm in @("apt-get", "dnf", "pacman", "zypper", "apk")) {
      if (Test-CommandExists $pm) { return $pm }
   }
   return $null
}

function Test-IsRoot {
   if ($IsWindows) { return $false }
   return ((id -u) -eq "0")
}

# Runs a command as root: directly when already root (containers), otherwise through sudo
function Invoke-Root {
   if (Test-IsRoot) {
      $command, $rest = $args
      & $command @rest
   }
   else {
      sudo @args
   }
}

# Installs a package with the native package manager of the current OS.
# $Ids: hashtable with keys winget / brew / apt-get / dnf / pacman / zypper / apk
# Throws when the package cannot be installed, so the installer UI can mark it as failed.
function Install-Package ([string] $Name, [hashtable] $Ids, [scriptblock] $Fallback = $null) {
   Write-Host "==> $Name"

   if ($IsWindows) {
      if (-not (Test-CommandExists "winget")) { throw "winget not found. Install 'App Installer' from the Microsoft Store." }
      if (-not $Ids.winget) { throw "$Name has no winget id." }
      winget install --id $Ids.winget --exact --silent --accept-source-agreements --accept-package-agreements
      # Already installed / no applicable upgrade are not errors
      if ($LASTEXITCODE -in @(-1978335189, -1978335135)) { $global:LASTEXITCODE = 0 }
      return
   }

   if ($IsMacOS) {
      if (-not (Test-CommandExists "brew")) { throw "Homebrew not found. See https://brew.sh" }
      if (-not $Ids.brew) { throw "$Name has no Homebrew formula." }
      brew install $Ids.brew
      return
   }

   # Linux: prefer the distro package manager, then Homebrew, then the fallback
   $pm = Get-LinuxPackageManager
   if ($pm -and $Ids.ContainsKey($pm)) {
      switch ($pm) {
         "apt-get" {
            if (-not $script:AptUpdated) { Invoke-Root apt-get update; $script:AptUpdated = $true }
            Invoke-Root apt-get install -y $Ids[$pm]
         }
         "dnf"     { Invoke-Root dnf install -y $Ids[$pm] }
         "pacman"  { Invoke-Root pacman -S --needed --noconfirm $Ids[$pm] }
         "zypper"  { Invoke-Root zypper install -y $Ids[$pm] }
         "apk"     { Invoke-Root apk add $Ids[$pm] }
      }
      return
   }
   if ((Test-CommandExists "brew") -and $Ids.brew) {
      brew install $Ids.brew
      return
   }
   if ($Fallback) {
      & $Fallback
      return
   }
   throw "No supported package manager found for $Name."
}

function Install-LazygitFromRelease {
   # lazygit is not packaged in every distro (e.g. older Debian/Ubuntu, Fedora); use the GitHub release
   $arch = switch -Regex (uname -m) {
      "x86_64"          { "x86_64" }
      "aarch64|arm64"   { "arm64" }
      "armv6|armv7"     { "armv6" }
      default           { $null }
   }
   if (-not $arch) { throw "Unsupported architecture for lazygit." }
   $release = Invoke-RestMethod "https://api.github.com/repos/jesseduffield/lazygit/releases/latest"
   $version = $release.tag_name.TrimStart("v")
   $url = "https://github.com/jesseduffield/lazygit/releases/download/v$version/lazygit_${version}_Linux_$arch.tar.gz"
   $tmp = Join-Path ([System.IO.Path]::GetTempPath()) "lazygit"
   New-Item -ItemType Directory -Force -Path $tmp | Out-Null
   Invoke-WebRequest -Uri $url -OutFile (Join-Path $tmp "lazygit.tar.gz")
   tar -xzf (Join-Path $tmp "lazygit.tar.gz") -C $tmp lazygit
   New-Item -ItemType Directory -Force -Path "$HOME/.local/bin" | Out-Null
   Move-Item -Force (Join-Path $tmp "lazygit") "$HOME/.local/bin/lazygit"
   chmod +x "$HOME/.local/bin/lazygit"
}

# Official installer script for Linux / macOS (needs curl, unzip, realpath, dirname)
function Install-OhMyPoshScript {
   $missing = @("curl", "unzip", "realpath", "dirname") | Where-Object { -not (Test-CommandExists $_) }
   if ($missing -and $IsLinux) {
      # realpath and dirname come from coreutils
      $packages = $missing | ForEach-Object { if ($_ -in @("realpath", "dirname")) { "coreutils" } else { $_ } } | Select-Object -Unique
      foreach ($package in $packages) {
         Install-Package $package @{ "apt-get" = $package; dnf = $package; pacman = $package; zypper = $package; apk = $package }
      }
      $missing = @("curl", "unzip", "realpath", "dirname") | Where-Object { -not (Test-CommandExists $_) }
   }
   if ($missing) { throw "Oh My Posh installer needs: $($missing -join ', ')" }

   $bin = Join-Path $HOME ".local/bin"
   New-Item -ItemType Directory -Force -Path $bin | Out-Null
   bash -c "curl -fsSL https://ohmyposh.dev/install.sh | bash -s -- -d '$bin'"
}

function Install-OhMyPosh {
   Write-Host "==> Oh My Posh"

   if ($IsWindows) {
      if (Test-CommandExists "winget") {
         Install-Package "Oh My Posh" @{ winget = "JanDeDobbeleer.OhMyPosh" }
      }
      else {
         # No winget (Windows Server / LTSC): official PowerShell installer
         Set-ExecutionPolicy Bypass -Scope Process -Force
         Invoke-Expression ((New-Object System.Net.WebClient).DownloadString("https://ohmyposh.dev/install.ps1"))
      }
   }
   elseif (Test-CommandExists "brew") {
      # macOS, or Linux with Homebrew
      brew install jandedobbeleer/oh-my-posh/oh-my-posh
   }
   else {
      # Linux without Homebrew, or macOS without Homebrew
      Install-OhMyPoshScript
   }

   Update-SessionPath
   if (-not (Test-CommandExists "oh-my-posh")) {
      throw "oh-my-posh was installed but is not on PATH."
   }
   oh-my-posh version
}

function Install-NerdFont {
   Update-SessionPath
   if (-not (Test-CommandExists "oh-my-posh")) { throw "oh-my-posh is required to install the font." }
   # 3270, same font as 3270.zip in this repo
   if ($IsWindows) { oh-my-posh font install 3270 --user }
   else            { oh-my-posh font install 3270 }
}

function Install-ProfileModules {
   foreach ($module in @("PSReadLine", "Terminal-Icons", "z", "PSFzf")) {
      if (-not (Get-Module -ListAvailable -Name $module)) {
         Write-Host "==> $module"
         Install-Module -Name $module -Repository PSGallery -Scope CurrentUser -Force -AllowClobber -ErrorAction Stop
      }
   }
   # Install-Module discordrpc -Scope CurrentUser
}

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

function NvimConfigPath {
   if ($IsWindows) { return Join-Path $Env:LOCALAPPDATA "nvim" }
   $base = if ($Env:XDG_CONFIG_HOME) { $Env:XDG_CONFIG_HOME } else { Join-Path $HOME ".config" }
   return Join-Path $base "nvim"
}
# git clone https://github.com/github/copilot.vim.git (Join-Path (NvimConfigPath) "pack/github/start/copilot.vim")

function Get-ProfileCacheDir {
   if ($IsWindows) { return Join-Path $Env:LOCALAPPDATA "nvim-pwd" }
   $base = if ($Env:XDG_CACHE_HOME) { $Env:XDG_CACHE_HOME } else { Join-Path $HOME ".cache" }
   return Join-Path $base "nvim-pwd"
}

# The theme is downloaded once and cached, so the shell starts fast and works offline.
# Delete the cached file to download it again.
function omp_default_theme() {
   if (-not (Test-CommandExists "oh-my-posh")) { return }
   $cacheDir = Get-ProfileCacheDir
   $theme = Join-Path $cacheDir (Split-Path $OMP_THEME -Leaf)
   if (-not (Test-Path $theme)) {
      try {
         New-Item -ItemType Directory -Force -Path $cacheDir | Out-Null
         Invoke-WebRequest -Uri $OMP_THEME -OutFile $theme -UseBasicParsing -TimeoutSec 10
      }
      catch {
         Remove-Item -Path $theme -ErrorAction SilentlyContinue
         $theme = $OMP_THEME
      }
   }
   oh-my-posh init pwsh --config $theme | Invoke-Expression
}

## PATH on Linux / macOS: pwsh does not read ~/.profile, so ~/.local/bin and Homebrew
## would be missing and oh-my-posh, lazygit, etc. would not be found at startup
if (-not $IsWindows) {
   Update-SessionPath
}

## Ultilities (Optional)
function which ($command) {
   Get-Command -Name $command -ErrorAction SilentlyContinue |
      Select-Object -ExpandProperty Path -ErrorAction SilentlyContinue
}

function Cleaning {
   Clear-Host
   $Ui = (Get-Host).UI.RawUI
   $Height = $Ui.WindowSize.Height
   $Coordinates = New-Object System.Management.Automation.Host.Coordinates 0,($Height - 1)
   $Ui.CursorPosition = $Coordinates
}

function oakcam {
   $py = if (Test-CommandExists "python3") { "python3" } else { "python" }
   & $py (Join-Path $DEPTHAI "depthai_demo.py") --app=uvc
}

function Llama {
   ## llama-cli --hf-repo $MODEL_REPO --hf-file $MODEL_FILE -t 4 -fa on --mlock --prio 3 --ctx-size 8192 --batch-size 1024 --ubatch-size 256 --no-mmap -cnv
   llama-cli --hf-repo $MODEL_REPO --hf-file $MODEL_FILE
}

function LlamaServer {
   ## llama-server --hf-repo $MODEL_REPO --hf-file $MODEL_FILE -t 4 -fa on --mlock --prio 3 --ctx-size 10240 --batch-size 1024 --ubatch-size 256 --jinja --cache-reuse 0 --alias qwen3 --port 8080
   llama-server --hf-repo $MODEL_REPO --hf-file $MODEL_FILE --alias qwen3 --port 8080
}

function CodeAider {
   aider --openai-api-base http://localhost:8080/v1 --openai-api-key no-key-needed --model openai/qwen3 --edit-format whole
}

function CloudAider {
   aider --model openrouter/z-ai/glm-4.5-air:free --edit-format whole
}

if ($IsWindows) {
   function ctt {
      irm christitus.com/win | iex
   }
}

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

## Alias (Optional)
Set-Alias g git
Set-Alias ll Get-ChildItem
if ($IsWindows -and -not (Test-CommandExists "grep")) {
   Set-Alias grep findstr
}
Set-Alias -Name clr -Value Cleaning

## Oh My Posh
omp_default_theme

## Chocolatey (Windows only)
if ($IsWindows -and $env:ChocolateyInstall) {
   $ChocolateyProfile = Join-Path $env:ChocolateyInstall "helpers\chocolateyProfile.psm1"
   if (Test-Path $ChocolateyProfile) {
      Import-Module "$ChocolateyProfile"
   }
}

## Discord Presence
## $params = @{
## Details      = "Version $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"
## State        = (Split-Path -Path $pwd -Leaf)
## Start        = "Now"
## UpdateScript = {
##       Update-DSRichPresence -State (Split-Path -Path $pwd -Leaf)
##    }
## }
## Start-DSClient @params

clr
