@echo off
chcp 65001 >nul
fltmc >nul 2>&1 || (
    powershell.exe -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0SpiritCityFastPomodoro.ps1" -Action Install
pause
