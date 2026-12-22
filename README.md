## Clone PowerShell configuration

Requires [PowerShell 7+](https://learn.microsoft.com/powershell/scripting/install/installing-powershell) (`pwsh`). The profile also loads in Windows PowerShell 5.1.

Check where your shell loads its profile from (run inside `pwsh`):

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

There are two ways to install it. Pick one.

### Option A: clone straight into the profile folder (recommended)

Back up the folder first if it already exists, because `git clone` needs an empty or missing folder.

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

Useful when you keep your dotfiles in another folder. `$PROFILE` becomes a one-line file that
dot-sources the repo's profile. It must point at the `.ps1` file, not at the folder.

With this option the repo's `powershell.config.json` is not in the profile folder, so PowerShell does not pick it up.
The scripts in `scripts/` are found relative to the repo's profile file, so they load from wherever you cloned it.

Windows (`pwsh`):

```powershell
$repo = Join-Path $HOME "dotfiles\nvim-pwd"
git clone -b powershell-crossplatform https://github.com/eastanganelli/nvim-pwd.git $repo
New-Item -ItemType Directory -Force (Split-Path $PROFILE) | Out-Null
Set-Content $PROFILE ". `"$repo\Microsoft.PowerShell_profile.ps1`""
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
. $PROFILE
```

To also load it in Windows PowerShell 5.1, run the last four lines again inside `powershell.exe`, with the same `$repo` path.

Linux (`pwsh`):

```powershell
$repo = Join-Path $HOME "dotfiles/nvim-pwd"
git clone -b powershell-crossplatform https://github.com/eastanganelli/nvim-pwd.git $repo
New-Item -ItemType Directory -Force (Split-Path $PROFILE) | Out-Null
Set-Content $PROFILE ". `"$repo/Microsoft.PowerShell_profile.ps1`""
. $PROFILE
```

macOS (`pwsh`):

```powershell
$repo = Join-Path $HOME "dotfiles/nvim-pwd"
git clone -b powershell-crossplatform https://github.com/eastanganelli/nvim-pwd.git $repo
New-Item -ItemType Directory -Force (Split-Path $PROFILE) | Out-Null
Set-Content $PROFILE ". `"$repo/Microsoft.PowerShell_profile.ps1`""
. $PROFILE
```

Change `dotfiles/nvim-pwd` to wherever you want the repo. `Set-Content` overwrites `$PROFILE`, so copy anything you need from it first.
Check the result with `Get-Content $PROFILE`; it should print one line like `. "<your home>/dotfiles/nvim-pwd/Microsoft.PowerShell_profile.ps1"`.

### Install the tools

Then, inside `pwsh`, install the tools used by the profile:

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

Keys: `↑`/`↓` or `j`/`k` move, `Space` toggles, `a` toggles all, `Enter` installs, `q`/`Esc` quits.
While installing, each row shows `…` running, `✓` ok, `✗` failed. Package output goes to
`nvim-pwd-install.log` in the temp folder. Legacy Windows console gets an ASCII box.
On Linux, `sudo` credentials are asked once before the menu.

`ModuleInstallers` detects the OS and uses:

| OS | Package manager |
|----|-----------------|
| Windows | `winget` |
| macOS | Homebrew (`brew`) |
| Linux | `apt-get`, `dnf`, `pacman`, `zypper` or `apk`; Homebrew if present; GitHub release / official script as fallback |

It installs Oh My Posh, fzf, lazygit, the 3270 Nerd Font and the PowerShell modules PSReadLine, Terminal-Icons, z and PSFzf (`Install-Module -Scope CurrentUser`).

## Contents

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
    ├── functions.ps1                  # which, clr, Llama, LlamaServer, aider, oakcam, ctt
    ├── modules.ps1                    # PSReadLine, Terminal-Icons, PSFzf imports
    └── aliases.ps1                    # g, ll, grep, clr
```

`Microsoft.PowerShell_profile.ps1` and `powershell.config.json` must stay at the root: PowerShell looks for them there.
Edit the variables at the top of `Microsoft.PowerShell_profile.ps1` (model, theme URL, paths) to customize.

PowerShell modules and the 3270 Nerd Font are not stored in the repo; `ModuleInstallers` installs them.
On Windows with Option A, `Install-Module` writes to `Modules/` inside this folder, which is git-ignored.

The NeoVim config lives in the [`nvim`](https://github.com/eastanganelli/nvim-pwd/tree/nvim) branch.

The Oh My Posh theme is downloaded once and cached in `%LOCALAPPDATA%\nvim-pwd` (Windows)
or `~/.cache/nvim-pwd` (Linux / macOS). Delete the cached `.omp.json` to download it again.

With fzf and PSFzf installed, `Ctrl+T` searches files and `Ctrl+R` searches history.

## PowerShell setup (Windows, Linux, macOS)

- [winget](https://learn.microsoft.com/windows/package-manager/) / [Homebrew](https://brew.sh/) / distro package manager
- [Git](https://git-scm.com/)
- [Oh My Posh](https://ohmyposh.dev/) - Prompt theme engine
- [Terminal Icons](https://github.com/devblackops/Terminal-Icons) - Folder and file icons
- [PSReadLine](https://docs.microsoft.com/en-us/powershell/module/psreadline/) - Cmdlets for customizing the editing environment, used for autocompletion
- [z](https://www.powershellgallery.com/packages/z) - Directory jumper
- [PSFzf](https://github.com/kelleyma49/PSFzf) - Fuzzy finder
- [fzf](https://github.com/junegunn/fzf) - Fuzzy finder binary
- [lazygit](https://github.com/jesseduffield/lazygit) - Git TUI

## Repo fork of Craftzdog

- [dotfiles-public](https://github.com/craftzdog/dotfiles-public)
