@echo off
rem Ejecuta las pruebas de regresion sin depender de la politica de ejecucion.
rem Equivale a: pwsh -NoProfile -ExecutionPolicy Bypass -File tests/pruebas.ps1
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0tests\pruebas.ps1"
pause
