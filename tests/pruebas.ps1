#Requires -Version 7.0
# pruebas.ps1 - Pruebas de regresion SIN GUI (no necesitan Windows ni adb ni scrcpy).
# Ejecutar:  pwsh -NoProfile -File tests/pruebas.ps1   (o doble clic en pruebas.bat)
# Si Windows lo bloquea ("is not digitally signed"): ver README.md, Solucion de problemas.
# Orquesta las partes por dominio y suma un unico resultado:
#   lib-pruebas.ps1 (base), pruebas-adb, pruebas-args, pruebas-perfiles, pruebas-equivalencia, pruebas-lanzamiento, pruebas-transferencia, pruebas-ftp, pruebas-gestion, pruebas-ftp-copia, pruebas-ftp-mover, pruebas-ftp-abrir, pruebas-temas, pruebas-scroll, pruebas-splash.
param([string]$Root = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
$script:Total = 0
$script:Fallos = 0

foreach ($parte in 'lib-pruebas','pruebas-adb','pruebas-args','pruebas-perfiles','pruebas-equivalencia','pruebas-lanzamiento','pruebas-transferencia','pruebas-ftp','pruebas-gestion','pruebas-ftp-copia','pruebas-ftp-mover','pruebas-ftp-abrir','pruebas-temas','pruebas-scroll','pruebas-splash') {
    . (Join-Path $PSScriptRoot ($parte + '.ps1'))
}

Remove-Item $script:ToolLog, $script:IniFile -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $script:ScriptDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host ''
Write-Host ("Resultado: " + ($script:Total - $script:Fallos) + "/" + $script:Total + " pruebas OK")
if ($script:Fallos -gt 0) { exit 1 } else { exit 0 }
