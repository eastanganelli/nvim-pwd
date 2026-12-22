# Utility functions
# Loaded by Microsoft.PowerShell_profile.ps1

function NvimConfigPath {
   if ($IsWindows) { return Join-Path $Env:LOCALAPPDATA "nvim" }
   $base = if ($Env:XDG_CONFIG_HOME) { $Env:XDG_CONFIG_HOME } else { Join-Path $HOME ".config" }
   return Join-Path $base "nvim"
}
# git clone https://github.com/github/copilot.vim.git (Join-Path (NvimConfigPath) "pack/github/start/copilot.vim")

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
