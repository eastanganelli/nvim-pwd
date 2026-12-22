# nvim-pwd: PowerShell profile

A cross-platform PowerShell profile for **Windows, Linux and macOS**: an Oh My Posh prompt, fuzzy search, Git helpers, local LLM shortcuts and an interactive installer for all the tools it uses.

> This is the `powershell-crossplatform` branch. The NeoVim config lives in the [`nvim`](https://github.com/eastanganelli/nvim-pwd/tree/nvim) branch.

- [Features](#features)
- [Requirements](#requirements)
- [Install](#install)
- [Install the tools](#install-the-tools)
- [Usage](#usage)
- [Customize](#customize)
- [Project structure](#project-structure)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)
- [Credits](#credits)

## Features

- One profile for Windows, Linux and macOS (PowerShell 7, and it also loads in Windows PowerShell 5.1)
- `ModuleInstallers`: an interactive installer menu that uses each OS's own package manager
- [Oh My Posh](https://ohmyposh.dev/) prompt, with the theme cached locally so the shell starts fast and works offline
- History-based predictions ([PSReadLine](https://learn.microsoft.com/powershell/module/psreadline/)), file icons ([Terminal-Icons](https://github.com/devblackops/Terminal-Icons)), directory jumping ([z](https://www.powershellgallery.com/packages/z))
- Fuzzy file and history search with [fzf](https://github.com/junegunn/fzf) + [PSFzf](https://github.com/kelleyma49/PSFzf) (`Ctrl+T`, `Ctrl+R`)
- [lazygit](https://github.com/jesseduffield/lazygit), and shortcuts for [llama.cpp](https://github.com/ggml-org/llama.cpp) and [aider](https://aider.chat/)

## Requirements

- [PowerShell 7+](https://learn.microsoft.com/powershell/scripting/install/installing-powershell) (`pwsh`)
- [Git](https://git-scm.com/)
- A package manager:

| OS | Package manager |
|----|-----------------|
| Windows | `winget` (built into Windows 10/11; without it, the official scripts are used) |
| macOS | [Homebrew](https://brew.sh/) (recommended; without it, the official scripts are used) |
| Linux | `apt-get`, `dnf`, `pacman`, `zypper` or `apk`, plus `sudo`; Homebrew is used if present |

Installing `pwsh`:

```sh
# Windows
winget install --id Microsoft.PowerShell --exact

# macOS
brew install powershell

# Linux (any distro with snap). Debian/Ubuntu/Fedora packages: see the link above
sudo snap install powershell --classic
```

## Install

First, check where your shell loads its profile from. Run this inside `pwsh`:

```powershell
$PROFILE
```

| OS | Default `$PROFILE` |
|----|--------------------|
| Windows (`pwsh`) | `$HOME\Documents\PowerShell\Microsoft.PowerShell_profile.ps1` (under `OneDrive\Documents` if Documents is synced) |
| Windows PowerShell 5.1 (`powershell.exe`) | `$HOME\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1` |
| Linux | `~/.config/powershell/Microsoft.PowerShell_profile.ps1` |
| macOS | `~/.config/powershell/Microsoft.PowerShell_profile.ps1` |

On Linux and macOS folder names are case-sensitive: the folder must be `powershell`, not `PowerShell`.

There are two ways to install. Pick one.

### Option A: clone into the profile folder (recommended)

The repo becomes your profile folder. `git clone` needs a missing or empty folder, so these commands back up an existing one first.

Windows (`pwsh`):

```powershell
$dir = Split-Path $PROFILE
if (Test-Path $dir) { Rename-Item $dir "$dir.bak" }
git clone -b powershell-crossplatform https://github.com/eastanganelli/nvim-pwd.git $dir
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

Linux / macOS:

```sh
[ -d ~/.config/powershell ] && mv ~/.config/powershell ~/.config/powershell.bak
git clone -b powershell-crossplatform https://github.com/eastanganelli/nvim-pwd.git ~/.config/powershell
```

Open a new `pwsh` and the profile loads.

### Option B: clone anywhere and point `$PROFILE` at it

Use this if you keep your dotfiles in another folder. `$PROFILE` becomes a one-line file that loads the repo's profile.
It must point at the `.ps1` **file**, not at the folder.

`Set-Content` overwrites `$PROFILE`, so copy anything you need from it first.

Windows (`pwsh`):

```powershell
$repo = Join-Path $HOME "dotfiles\nvim-pwd"
git clone -b powershell-crossplatform https://github.com/eastanganelli/nvim-pwd.git $repo
New-Item -ItemType Directory -Force (Split-Path $PROFILE) | Out-Null
Set-Content $PROFILE ". `"$repo\Microsoft.PowerShell_profile.ps1`""
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
. $PROFILE
```

To also load it in Windows PowerShell 5.1, run the last four lines again inside `powershell.exe`, with the same `$repo`.

Linux / macOS (`pwsh`):

```powershell
$repo = Join-Path $HOME "dotfiles/nvim-pwd"
git clone -b powershell-crossplatform https://github.com/eastanganelli/nvim-pwd.git $repo
New-Item -ItemType Directory -Force (Split-Path $PROFILE) | Out-Null
Set-Content $PROFILE ". `"$repo/Microsoft.PowerShell_profile.ps1`""
. $PROFILE
```

Change `dotfiles/nvim-pwd` to wherever you want the repo. Check the result with `Get-Content $PROFILE`; it should print one line like
`. "<your home>/dotfiles/nvim-pwd/Microsoft.PowerShell_profile.ps1"`.

With this option, `powershell.config.json` is not in the profile folder, so PowerShell does not read it. That only matters on Windows (it sets the execution policy, which the `Set-ExecutionPolicy` line already does).

### Update

```sh
cd <repo folder>
git pull
```

Then run `. $PROFILE` or open a new terminal.

## Install the tools

Inside `pwsh`:

```powershell
ModuleInstallers        # interactive menu
ModuleInstallers -All   # default selection, no menu (CI / scripts)
```

```
╭─ nvim-pwd installer · Linux (apt-get) ─────────────╮
│ › [x] Oh My Posh                                   │
│   [x] fzf                                          │
│   [x] lazygit                                      │
│   [x] Nerd Font 3270                               │
│   [x] PowerShell modules                           │
│   [ ] Neovim                                       │
│   [ ] llama.cpp                                    │
├────────────────────────────────────────────────────┤
│  ↑↓ move  Space toggle  a all  Enter go  q quit    │
╰────────────────────────────────────────────────────╯
```

| Key | Action |
|-----|--------|
| `↑` / `↓` or `k` / `j` | Move |
| `Space` | Toggle the item |
| `a` | Toggle all |
| `Enter` | Install the checked items |
| `q` / `Esc` | Quit without installing |

While installing, each row shows `…` running, `✓` ok or `✗` failed. Package manager output goes to
`nvim-pwd-install.log` in your temp folder. On Linux, `sudo` asks for your password once, before the menu opens.
The legacy Windows console gets an ASCII box instead of the Unicode one.

What gets installed:

| Item | Windows | macOS | Linux |
|------|---------|-------|-------|
| Oh My Posh | winget (or official `install.ps1`) | brew (or official `install.sh`) | brew, else official `install.sh` into `~/.local/bin` (installs `curl`/`unzip` if missing) |
| fzf | winget | brew | distro package |
| lazygit | winget | brew | distro package, brew, or GitHub release into `~/.local/bin` |
| Nerd Font 3270 | `oh-my-posh font install` | same | same |
| PowerShell modules | PSReadLine, Terminal-Icons, z, PSFzf from the PowerShell Gallery (`-Scope CurrentUser`) | same | same |
| Neovim (off by default) | winget | brew | distro package |
| llama.cpp (off by default) | winget | brew | brew only |

When it finishes, run `. $PROFILE` and set your terminal font to **3270 Nerd Font**. Without a Nerd Font, the prompt icons show up as boxes.

## Usage

| Command | Description |
|---------|-------------|
| `ModuleInstallers [-All]` | Installer menu (see above) |
| `clr` | Clear the screen and put the prompt at the bottom |
| `which <command>` | Path of a command |
| `g` | `git` |
| `ll` | `Get-ChildItem` |
| `z <folder>` | Jump to a frequently used folder |
| `Ctrl+T` / `Ctrl+R` | Fuzzy file search / fuzzy history search (needs fzf + PSFzf) |
| `lazygit` | Git terminal UI |
| `Llama` | Chat with the configured GGUF model (`llama-cli`) |
| `LlamaServer` | Serve the model on `http://localhost:8080` (`llama-server`) |
| `CodeAider` | aider against the local `LlamaServer` |
| `CloudAider` | aider through OpenRouter |
| `oakcam` | DepthAI camera demo (needs `$env:DEPTHAI`) |
| `NvimConfigPath` | Path of the NeoVim config folder on this OS |
| `ctt` | Chris Titus Windows utility (Windows only; runs a remote script) |

`Llama`, `LlamaServer` and the aider commands need llama.cpp and aider installed. aider is not in the menu:
see [aider's install guide](https://aider.chat/docs/install.html).

## Customize

Settings live at the top of `Microsoft.PowerShell_profile.ps1`:

| Variable | Default | Used by |
|----------|---------|---------|
| `$MODEL_REPO`, `$MODEL_FILE` | Gemma GGUF on Hugging Face | `Llama`, `LlamaServer` |
| `$OMP_THEME` | Oh My Posh `1_shell` theme URL | prompt |
| `$DEPTHAI` | `$env:DEPTHAI` | `oakcam` |

The prompt theme is downloaded once and cached in `%LOCALAPPDATA%\nvim-pwd` (Windows) or `~/.cache/nvim-pwd`
(Linux / macOS). After changing `$OMP_THEME`, delete the cached `.omp.json` so the new one is downloaded.

To add personal functions or aliases, put them in `scripts/functions.ps1` or `scripts/aliases.ps1`.

## Project structure

```
.
├── Microsoft.PowerShell_profile.ps1   # entry point: settings + loads scripts/
├── powershell.config.json             # ExecutionPolicy RemoteSigned (Windows only)
└── scripts/
    ├── core/
    │   └── platform.ps1               # OS detection, PATH, package manager, sudo helpers
    ├── installer/
    │   ├── packages.ps1               # per-OS installers (winget / brew / apt, dnf, pacman, zypper, apk)
    │   └── menu.ps1                   # ModuleInstallers menu
    ├── prompt.ps1                     # Oh My Posh with cached theme
    ├── functions.ps1                  # utility functions
    ├── modules.ps1                    # PSReadLine, Terminal-Icons, PSFzf imports
    └── aliases.ps1                    # aliases
```

- `Microsoft.PowerShell_profile.ps1` and `powershell.config.json` must stay at the root: PowerShell looks for them there.
- The profile finds `scripts/` through `$PSScriptRoot` (its own folder), so Option A and Option B both work.
- Load order matters: `core/platform.ps1` first, then the PATH fix, then modules, aliases and the prompt.
- PowerShell modules and the font are not stored in the repo. On Windows with Option A, `Install-Module`
  writes to `Modules/` inside the repo folder; `.gitignore` ignores it.

## Troubleshooting

**The profile does not load (functions not found)**

1. Run `$PROFILE` and `Test-Path $PROFILE`. If it says `False`, the repo is not where PowerShell looks (see [Install](#install)).
2. On Linux / macOS, check the folder is `~/.config/powershell` (lowercase).
3. With Option B, `Get-Content $PROFILE` must point at the `.ps1` file, not the folder.
4. On Windows, check you opened `pwsh` (PowerShell 7) and not `powershell.exe` (5.1): they use different folders.
5. Load it by hand to see errors. `clr` at the end clears the screen, so comment it out first:
   ```powershell
   . $PROFILE
   ```

**`running scripts is disabled on this system` (Windows)**

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

**No prompt / `oh-my-posh` not found on Linux or macOS**

`pwsh` does not read `~/.profile`, so the profile adds `~/.local/bin`, `~/bin` and the Homebrew folders to PATH itself.
Check with `Get-Command oh-my-posh`. If it is missing, run `ModuleInstallers` again and look at the log.

**Icons show as boxes**

Set your terminal font to a Nerd Font (3270 Nerd Font is installed by the menu). On Linux, run `fc-cache -f` if it does not show up.

**An item failed in the menu**

Open `nvim-pwd-install.log` in your temp folder (`[System.IO.Path]::GetTempPath()`); the error is under that item's name.

## Contributing

Contributions are welcome: bug fixes, new tools in the installer, support for more distros.

1. Fork the repo and create a branch from `powershell-crossplatform`:
   ```sh
   git clone -b powershell-crossplatform https://github.com/<your-user>/nvim-pwd.git
   cd nvim-pwd
   git checkout -b feat/my-change
   ```
2. Make your change in the right file (see [Project structure](#project-structure)):
   - **New command or alias**: `scripts/functions.ps1` or `scripts/aliases.ps1`.
   - **New tool in the installer**: add an entry to `Get-InstallerItems` in `scripts/installer/menu.ps1`. Use
     `Install-Package "<name>" @{ winget = "..."; brew = "..."; "apt-get" = "..."; dnf = "..."; pacman = "..."; zypper = "..."; apk = "..." }`,
     with a fallback script block for distros that do not package it. Install functions must **throw** on failure,
     so the menu can mark the item as failed.
   - **OS-specific code**: always guard it with `$IsWindows`, `$IsLinux` or `$IsMacOS`, and build paths with `Join-Path`, never hard-coded `\` or `/`.
3. Keep `.ps1` files **ASCII only**. Windows PowerShell 5.1 reads files without a BOM as ANSI, so non-ASCII characters break.
   Use `[char]0x2713` and similar for symbols (see `Get-InstallerGlyphs`).
4. Test it:
   ```powershell
   # Syntax check of every script
   Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object {
      $errors = $null
      [System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$null, [ref]$errors) | Out-Null
      if ($errors) { $_.FullName; $errors }
   }

   # Load the profile in a clean session
   pwsh -NoProfile -Command ". ./Microsoft.PowerShell_profile.ps1; Get-Command ModuleInstallers"
   ```
   If you touched the installer, try it on every OS you can (a Linux container or VM is fine for the distro package managers).
5. Commit using [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `refactor:`), for example
   `feat(installer): add ripgrep`.
6. Push your branch and open a pull request against `powershell-crossplatform`. Say which OS you tested on.

Bugs and ideas: open an [issue](https://github.com/eastanganelli/nvim-pwd/issues) with your OS, `$PSVersionTable.PSVersion`
and the error (or the relevant part of `nvim-pwd-install.log`).

## Credits

Originally forked from [craftzdog/dotfiles-public](https://github.com/craftzdog/dotfiles-public).
