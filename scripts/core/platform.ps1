# OS detection and shared helpers (PATH, package manager detection, root/sudo)
# Loaded by Microsoft.PowerShell_profile.ps1

## Platform detection (Windows PowerShell 5.1 has no $IsWindows/$IsLinux/$IsMacOS)
if ($PSVersionTable.PSVersion.Major -lt 6) {
   $IsWindows = $true
   $IsLinux   = $false
   $IsMacOS   = $false
}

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
