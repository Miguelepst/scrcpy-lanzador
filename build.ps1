#Requires -Version 7.0
<#
  build.ps1 - Une los modulos de src/ en un unico lanzador distribuible.

  Uso:
    pwsh -File build.ps1          # valida sintaxis y genera dist/scrcpy_wifi.ps1
    pwsh -File build.ps1 -Run     # ademas ejecuta el lanzador generado
    doble clic en build.bat       # lo mismo, inmune a la politica de ejecucion

  Ademas copia launcher/scrcpy_wifi.vbs (principal, sin destello de consola) y
  launcher/scrcpy_wifi.bat (respaldo) a dist/ junto al .ps1, normalizados a CRLF.
  Si falta un launcher, el build falla antes de escribir nada. Si Windows ya no
  tiene VBScript (vbscript.dll), avisa en amarillo: usar el .bat y activar VBScript.

  Si Windows dice "is not digitally signed" (SecurityError): es la politica de
  ejecucion + la marca de "descargado de Internet" del zip, no el codigo.
  Arreglo: Get-ChildItem -Recurse -File | Unblock-File   (ver README.md)

  Los modulos se unen en orden alfabetico (prefijo numerico: 00, 10, ... 90).
  Cada modulo contiene solo funciones o datos; 90-main.ps1 es el unico que
  ejecuta el arranque. La validacion de sintaxis por modulo detecta parches
  de IA rotos ANTES de ejecutar.

  Para usarlo: copia dist/scrcpy_wifi.ps1, .vbs y .bat a la carpeta
  de scrcpy (donde estan adb.exe y scrcpy.exe).
#>
[CmdletBinding()]
param(
    [string]$SrcDir  = (Join-Path $PSScriptRoot 'src'),
    [string]$OutFile = (Join-Path $PSScriptRoot 'dist/scrcpy_wifi.ps1'),
    [string]$Launcher = (Join-Path $PSScriptRoot 'launcher/scrcpy_wifi.bat'),
    [string]$LauncherVbs = (Join-Path $PSScriptRoot 'launcher/scrcpy_wifi.vbs'),
    [string]$VbsDll = (Join-Path ([Environment]::SystemDirectory) 'vbscript.dll'),
    [switch]$Run
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $SrcDir)) { throw "No existe la carpeta de modulos: $SrcDir" }
$modules = Get-ChildItem -Path $SrcDir -Filter '*.ps1' | Sort-Object Name
if (-not $modules) { throw "No hay modulos .ps1 en $SrcDir" }
if (-not (Test-Path -LiteralPath $Launcher)) { throw "Falta el launcher: $Launcher" }
if (-not (Test-Path -LiteralPath $LauncherVbs)) { throw "Falta el launcher: $LauncherVbs" }

# 1) Validar la sintaxis de cada modulo por separado
$hadErrors = $false
foreach ($m in $modules) {
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($m.FullName, [ref]$null, [ref]$errors) | Out-Null
    if ($errors -and $errors.Count -gt 0) {
        $hadErrors = $true
        Write-Host "ERROR de sintaxis en $($m.Name):" -ForegroundColor Red
        foreach ($e in $errors) {
            Write-Host ("  linea {0}: {1}" -f $e.Extent.StartLineNumber, $e.Message) -ForegroundColor Red
        }
    }
}
if ($hadErrors) { throw 'Corrige los errores de sintaxis antes de construir.' }

# 2) Concatenar en orden
$sb = [System.Text.StringBuilder]::new()
[void]$sb.AppendLine("# GENERADO por build.ps1 el $(Get-Date -Format 'yyyy-MM-dd HH:mm') - NO editar aqui; editar src/")
foreach ($m in $modules) {
    [void]$sb.AppendLine()
    [void]$sb.AppendLine("# ===== $($m.Name) =====")
    [void]$sb.AppendLine((Get-Content -Raw -Path $m.FullName))
}

New-Item -ItemType Directory -Force -Path (Split-Path $OutFile) | Out-Null
Set-Content -Path $OutFile -Value $sb.ToString() -Encoding utf8
Write-Host "Generado: $OutFile ($($modules.Count) modulos)" -ForegroundColor Green

# 3) Copiar el launcher .bat a dist/ con CRLF (cmd.exe lo exige; no depende del editor)
$batOut = Join-Path (Split-Path $OutFile) 'scrcpy_wifi.bat'
$bat = (Get-Content -Raw -LiteralPath $Launcher) -replace "`r?`n", "`r`n"
[IO.File]::WriteAllText($batOut, $bat, [Text.UTF8Encoding]::new($false))
Write-Host "Copiado:  $batOut" -ForegroundColor Green

# 4) Copiar el launcher .vbs (principal) con CRLF y avisar si Windows ya no trae VBScript
$vbsOut = Join-Path (Split-Path $OutFile) 'scrcpy_wifi.vbs'
$vbs = (Get-Content -Raw -LiteralPath $LauncherVbs) -replace "`r?`n", "`r`n"
[IO.File]::WriteAllText($vbsOut, $vbs, [Text.UTF8Encoding]::new($false))
Write-Host "Copiado:  $vbsOut" -ForegroundColor Green
if (-not (Test-Path -LiteralPath $VbsDll)) {
    Write-Host 'AVISO: este Windows no tiene VBScript (falta vbscript.dll): scrcpy_wifi.vbs no abrira nada.' -ForegroundColor Yellow
    Write-Host '       Abre la app con scrcpy_wifi.bat (respaldo) o activa VBScript en Configuracion > Sistema > Caracteristicas opcionales.' -ForegroundColor Yellow
}

if ($Run) { & pwsh -NoProfile -File $OutFile }
