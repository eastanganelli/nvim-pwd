# nvim-pwd PowerShell profile (Windows, Linux, macOS)
# This file only holds settings and loads the scripts in ./scripts.
# $PSScriptRoot is this file's folder, so it works both when the repo is the
# profile folder and when $PROFILE dot-sources this file from somewhere else.

## Variables
$DEV = $Env:WINAPPS
$DEPTHAI = $Env:DEPTHAI
$MODEL_REPO = "zelk12/Caveman_gemma-4-E2B_checkpoint-5550-Q6_K-GGUF"
$MODEL_FILE = "caveman_gemma-4-e2b_checkpoint-5550-q6_k.gguf"
$OMP_THEME = "https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/refs/heads/main/themes/1_shell.omp.json"
## $PYTHON = $Env:PYTHON

$ProfileRoot = $PSScriptRoot

## Load scripts (order matters: platform helpers first)
foreach ($file in @(
      "core/platform.ps1",
      "installer/packages.ps1",
      "installer/menu.ps1",
      "prompt.ps1",
      "functions.ps1"
   )) {
   . (Join-Path (Join-Path $ProfileRoot "scripts") $file)
}

## PATH on Linux / macOS: pwsh does not read ~/.profile, so ~/.local/bin and Homebrew
## would be missing and oh-my-posh, lazygit, etc. would not be found at startup
if (-not $IsWindows) {
   Update-SessionPath
}


## Modules and aliases (after PATH, so fzf is found)
. (Join-Path (Join-Path $ProfileRoot "scripts") "modules.ps1")
. (Join-Path (Join-Path $ProfileRoot "scripts") "aliases.ps1")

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

