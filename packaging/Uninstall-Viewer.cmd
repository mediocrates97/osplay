@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Uninstall-Viewer.ps1" %*
set "OSPLAY_STATUS=%ERRORLEVEL%"
pause
exit /b %OSPLAY_STATUS%
