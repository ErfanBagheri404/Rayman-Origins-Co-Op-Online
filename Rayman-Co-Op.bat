@echo off
rem Rayman Origins Online Co-Op - Windows wizard entry point.
rem Portable release: Play launches Rayman Origins Co-op.exe directly, no WSL. Source build: native exe preferred; WSL2 fallback.
rem Double-click for the menu, or pass: install | play | check | restore | guide | help
setlocal EnableExtensions
chcp 65001 >nul
set "WSL_UTF8=1"
set "LAUNCHER=%~dp0scripts\windows-launcher.ps1"
if not exist "%LAUNCHER%" (
  echo.
  echo [ERROR] scripts\windows-launcher.ps1 was not found next to this .bat.
  echo Keep the release folder together and try again.
  echo.
  pause
  exit /b 1
)
where powershell.exe >nul 2>nul
if errorlevel 1 (
  echo.
  echo [ERROR] Windows PowerShell was not found. This wizard needs Windows 10 or 11.
  echo.
  pause
  exit /b 1
)
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%LAUNCHER%" %*
set "RC=%ERRORLEVEL%"
exit /b %RC%
