@echo off
cd /d "%~dp0"
start "" pwsh.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0scrcpy_wifi.ps1"
