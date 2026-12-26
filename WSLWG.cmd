@echo off
setlocal DisableDelayedExpansion
if not exist "%~dp0WSLWG.exe" (
    powershell.exe -NoProfile -File "%~dp0picker\build.ps1"
    if errorlevel 1 exit /b 1
)
start "" "%~dp0WSLWG.exe"
