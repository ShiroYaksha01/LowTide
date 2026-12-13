$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $PSScriptRoot
$venvPath = Join-Path $projectRoot ".venv"
$venvPython = Join-Path $venvPath "Scripts\python.exe"
$wheelDirectory = Join-Path $projectRoot ".godot\tooling"
$wheelPath = Join-Path $wheelDirectory "godot_ai-5.0.45-py3-none-any.whl"
$wheelUrl = "https://github.com/bebabinlarsson-blip/Godot-MCP/releases/download/v5.0.45/godot_ai-5.0.45-py3-none-any.whl"

if (-not (Test-Path -LiteralPath $venvPython)) {
    $pythonCommand = Get-Command python -ErrorAction Stop
    & $pythonCommand.Source -m venv $venvPath
    if ($LASTEXITCODE -ne 0) {
        throw "Could not create the project-local Python environment."
    }
}

New-Item -ItemType Directory -Force -Path $wheelDirectory | Out-Null
Invoke-WebRequest -Uri $wheelUrl -OutFile $wheelPath
& $venvPython -m pip install --disable-pip-version-check --only-binary=:all: $wheelPath
if ($LASTEXITCODE -ne 0) {
    throw "Could not install the pinned Godot MCP backend wheel."
}

& (Join-Path $venvPath "Scripts\godot-ai.exe") --version
if ($LASTEXITCODE -ne 0) {
    throw "The Godot MCP backend did not report its version after installation."
}
