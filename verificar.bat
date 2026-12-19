@echo off
rem Puerta de calidad local: build + regresion + arquitectura. No usa IA ni red.
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0build.ps1"
if errorlevel 1 goto :fail
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0tests\pruebas.ps1"
if errorlevel 1 goto :fail
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0tests\probar-build.ps1"
if errorlevel 1 goto :fail
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0tests\probar-handoff.ps1"
if errorlevel 1 goto :fail
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0tests\probar-resumen-logs.ps1"
if errorlevel 1 goto :fail
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0tests\probar-auditar.ps1"
if errorlevel 1 goto :fail
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0tests\probar-indice-modulos.ps1"
if errorlevel 1 goto :fail
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0tests\probar-apoyo.ps1"
if errorlevel 1 goto :fail
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\auditar.ps1"
if errorlevel 1 goto :fail
echo.
echo TODO OK. Falta la prueba manual en Windows si tocaste GUI, dispositivos o lanzamiento.
pause
exit /b 0
:fail
echo.
echo NO INTEGRAR: revisa el error de arriba. Restaura el ultimo commit/copia si hace falta.
pause
exit /b 1
