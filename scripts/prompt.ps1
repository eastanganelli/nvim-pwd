# Oh My Posh prompt with a cached theme
# Loaded by Microsoft.PowerShell_profile.ps1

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
