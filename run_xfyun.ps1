param(
  [string]$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
)

function Load-DotEnv {
  param([string]$Path)
  if (-not (Test-Path $Path)) { return }
  Get-Content $Path -Encoding UTF8 | ForEach-Object {
    $line = $_.Trim()
    if ($line.Length -eq 0 -or $line -match '^\s*#') { return }

    # 支援 export KEY=VAL 或 KEY=VAL
    if ($line -match '^\s*export\s+(.+?)=(.*)$') { $key=$matches[1]; $val=$matches[2] }
    elseif ($line -match '^(.*?)=(.*)$') { $key=$matches[1]; $val=$matches[2] }
    else { return }

    $key = $key.Trim()
    $val = $val.Trim()

    # 移除外層引號並處理常見 escaped sequence
    if ($val -match '^"(.*)"$') { $val = $matches[1] }
    elseif ($val -match "^'(.*)'$") { $val = $matches[1] }

    $val = $val -replace '\\n', "`n"
    $val = $val -replace '\\r', "`r"
    $val = $val -replace '\\t', "`t"

    # 不將變數寫入系統層級，只設定到目前 Process
    [System.Environment]::SetEnvironmentVariable($key, $val, 'Process')
  }
}

$envFile = Join-Path $ScriptDir '.env'
Load-DotEnv -Path $envFile

# 執行 venv 裡的 python（若不存在則 fallback 到系統 python）
$venvPy = Join-Path $ScriptDir 'venv\Scripts\python.exe'
if (-not (Test-Path $venvPy)) { $venvPy = 'python' }
$pyScript = Join-Path $ScriptDir 'xfyun_iat_ws.py'
& $venvPy $pyScript
