@echo off
SET SCRIPT_DIR=%~dp0
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%run_xfyun.ps1"
EXIT /B %ERRORLEVEL%
