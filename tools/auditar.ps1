#Requires -Version 7.0
# Auditoria local sin IA y sin red. Ejecutar despues de build.ps1 y pruebas.ps1.
param([string]$Root = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
$errors = @(); $warnings = @()
$src = Join-Path $Root 'src'
$modules = @(Get-ChildItem -LiteralPath $src -Filter '*.ps1' | Sort-Object Name)
$contracts = Get-Content -Raw -LiteralPath (Join-Path $Root 'CONTRATOS.md')
$functionNames = @{}
foreach ($m in $modules) {
    $text = Get-Content -Raw -LiteralPath $m.FullName
    $lines = @(Get-Content -LiteralPath $m.FullName).Count
    if ($lines -gt 300) { $errors += "$($m.Name): $lines lineas (maximo 300; dividir antes de integrar)" }
    elseif ($lines -gt 250) { $warnings += "$($m.Name): $lines lineas (planificar division)" }
    if ([System.Text.Encoding]::UTF8.GetBytes($text) | Where-Object { $_ -gt 127 }) { $errors += "$($m.Name): contiene no ASCII" }
    if ($text -match '\[DIAG\]') { $errors += "$($m.Name): contiene [DIAG] (logs temporales: quitar antes del commit)" }
    $parseErrors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($m.FullName, [ref]$null, [ref]$parseErrors)
    if ($parseErrors.Count) { $errors += "$($m.Name): $($parseErrors.Count) errores de sintaxis" }
    if ($contracts -notmatch [regex]::Escape($m.Name)) { $errors += "$($m.Name): falta en CONTRATOS.md" }
    foreach ($f in $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)) {
        if ($functionNames.ContainsKey($f.Name)) { $errors += "Funcion duplicada: $($f.Name) en $($m.Name) y $($functionNames[$f.Name])" }
        else { $functionNames[$f.Name] = $m.Name }
    }
}
if (@($contracts -split "`n").Count -gt 180) { $warnings += 'CONTRATOS.md supera 180 lineas: dividir en indice raiz + contratos por dominio' }
$readme = Get-Content -Raw -LiteralPath (Join-Path $Root 'README.md')
foreach ($d in 'tools','tests') {
    $p = Join-Path $Root $d
    if (-not (Test-Path -LiteralPath $p)) { continue }
    foreach ($f in Get-ChildItem -LiteralPath $p -File) {
        if ($readme -notmatch [regex]::Escape($f.Name)) { $errors += "$d/$($f.Name): no aparece en README.md (documentalo en el README)" }
    }
}
& (Join-Path $PSScriptRoot 'verificar-handoff.ps1') -Root $Root
if ($LASTEXITCODE -ne 0) { $errors += 'HANDOFF.md o archivos de otro proyecto (ver ERROR arriba); no integrar hasta corregir' }
$dist = Join-Path $Root 'dist/scrcpy_wifi.ps1'
if (-not (Test-Path -LiteralPath $dist)) { $errors += 'Falta dist/scrcpy_wifi.ps1; ejecuta build.ps1' }
else {
    $newest = ($modules | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime
    if ((Get-Item -LiteralPath $dist).LastWriteTime -lt $newest) { $errors += 'dist esta desactualizado respecto a src; ejecuta build.ps1' }
    $parseErrors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($dist, [ref]$null, [ref]$parseErrors)
    if ($parseErrors.Count) { $errors += "dist: $($parseErrors.Count) errores de sintaxis" }
}
foreach ($w in $warnings) { Write-Host ('AVISO ' + $w) -ForegroundColor Yellow }
foreach ($e in $errors) { Write-Host ('ERROR ' + $e) -ForegroundColor Red }
if ($errors.Count) { Write-Host "Auditoria FALLIDA: $($errors.Count) problema(s)." -ForegroundColor Red; exit 1 }
Write-Host "Auditoria OK: $($modules.Count) modulos, $($functionNames.Count) funciones, sin duplicados globales." -ForegroundColor Green
exit 0
