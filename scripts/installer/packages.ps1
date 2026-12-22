# Per-OS package installers used by ModuleInstallers
# Loaded by Microsoft.PowerShell_profile.ps1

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
   # 3270 Nerd Font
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
