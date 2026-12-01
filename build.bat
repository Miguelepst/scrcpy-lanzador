@echo off
rem Construye dist/scrcpy_wifi.ps1 sin depender de la politica de ejecucion.
rem Equivale a: pwsh -NoProfile -ExecutionPolicy Bypass -File build.ps1
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0build.ps1"
pause
