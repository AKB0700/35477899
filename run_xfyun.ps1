param(
  [string]$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
)

function Load-DotEnv {
  param([string]$Path)
  if (-not (Test-Path $Path)) { return }
  Get-Content $Path -Encoding UTF8 | ForEach-Object {
    $line = $_.Trim()
    if ($line.Length -eq 0 -or $line -match '^\s*#') { return }

    # Support both 'export KEY=VAL' and 'KEY=VAL' syntax
    if ($line -match '^\s*export\s+(.+?)=(.*)$') { $key=$matches[1]; $val=$matches[2] }
    elseif ($line -match '^(.*?)=(.*)$') { $key=$matches[1]; $val=$matches[2] }
    else { return }

    $key = $key.Trim()
    $val = $val.Trim()

    # Remove outer quotes and process common escape sequences
    if ($val -match '^"(.*)"$') { $val = $matches[1] }
    elseif ($val -match "^'(.*)'$") { $val = $matches[1] }

    $val = $val -replace '\\n', "`n"
    $val = $val -replace '\\r', "`r"
    $val = $val -replace '\\t', "`t"

    # Don't write variables at system level, only set for current process
    [System.Environment]::SetEnvironmentVariable($key, $val, 'Process')
  }
}

$envFile = Join-Path $ScriptDir '.env'
Load-DotEnv -Path $envFile

# Execute python from venv (fallback to system python if not exists)
$venvPy = Join-Path $ScriptDir 'venv\Scripts\python.exe'
if (-not (Test-Path $venvPy)) { $venvPy = 'python' }
$pyScript = Join-Path $ScriptDir 'xfyun_iat_ws.py'
& $venvPy $pyScript
