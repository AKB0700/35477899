param(
  [string]$TargetDir = "C:\opt\xfyun",
  [string]$TaskName = "XfyunIATUploader"
)
if (-not (Test-Path $PSScriptRoot)) {
  $PSScriptRoot = Get-Location
}
New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
$files = Get-ChildItem -Path $PSScriptRoot -File -Force | Where-Object { $_.Name -notmatch 'venv' }
foreach ($f in $files) {
  Copy-Item -Path $f.FullName -Destination (Join-Path $TargetDir $f.Name) -Force
}
$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) {
  Write-Error "Python not found. Please install from https://www.python.org/downloads/ and ensure python is in PATH."
  exit 1
}
& $python.Path -m venv (Join-Path $TargetDir "venv")
$venvPython = Join-Path $TargetDir "venv\Scripts\python.exe"
& $venvPython -m pip install --upgrade pip
& $venvPython -m pip install websocket-client python-dotenv
if ($LASTEXITCODE -ne 0) {
  Write-Error "pip install failed. Please check network connection or permissions."
  exit 1
}
$envFile = Join-Path $TargetDir ".env"
if (-not (Test-Path $envFile)) {
  @"
XFYUN_APPID=YOUR_APPID_HERE
XFYUN_AUDIO_FILE=$TargetDir\sample_16k_mono.wav
XFYUN_WS_URL=wss://itrans.xfyun.cn/v1/ai/service/v1/iat
"@ | Out-File -FilePath $envFile -Encoding utf8
}
$registerScript = Join-Path $TargetDir "register_task.ps1"
& powershell -ExecutionPolicy Bypass -File $registerScript -TaskName $TaskName -ScriptPath (Join-Path $TargetDir "run_xfyun.bat")
