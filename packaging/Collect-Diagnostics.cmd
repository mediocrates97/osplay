@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Collect-Diagnostics.ps1" %*
set "OSPLAY_STATUS=%ERRORLEVEL%"
pause
exit /b %OSPLAY_STATUS%
