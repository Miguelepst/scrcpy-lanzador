#Requires -Version 7.0
# Indice de modulos para estimar costo SIN leer codigo: nombre, lineas, KB y capa (por prefijo).
# Uso: pwsh tools\indice-modulos.ps1 [-Prefijo 49,68]   (solo informa; no modifica nada)
param([string]$Root = (Split-Path -Parent $PSScriptRoot), [string[]]$Prefijo)
$ErrorActionPreference = 'Stop'
$src = Join-Path $Root 'src'
$Prefijo = @($Prefijo | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })  # -File entrega '49,68' como un texto
if (-not (Test-Path -LiteralPath $src)) { Write-Host "ERROR falta la carpeta src en $Root" -ForegroundColor Red; exit 1 }
function Get-Capa([int]$n) {
    if ($n -le 25) { 'base' } elseif ($n -le 34) { 'motor/datos' } elseif ($n -le 48) { 'layout' }
    elseif ($n -le 69) { 'orquestacion' } elseif ($n -eq 70) { 'eventos' } else { 'main' }
}
$filas = foreach ($m in Get-ChildItem -LiteralPath $src -Filter '*.ps1' | Sort-Object Name) {
    if ($m.Name -notmatch '^(\d+)-') { continue }
    $n = [int]$Matches[1]
    if ($Prefijo.Count -and ($Prefijo -notcontains $Matches[1])) { continue }
    [pscustomobject]@{
        Modulo = $m.Name
        Lineas = @(Get-Content -LiteralPath $m.FullName).Count
        KB     = [math]::Round($m.Length / 1KB, 1)
        Capa   = Get-Capa $n
    }
}
if (-not $filas) { Write-Host 'Sin modulos que coincidan.'; exit 0 }
$filas | Format-Table -AutoSize | Out-String -Width 120 | Write-Host
$t = $filas | Measure-Object Lineas, KB -Sum
Write-Host ("Total: {0} modulos, {1} lineas, {2} KB (umbral caro: >3 modulos o >30 KB)" -f @($filas).Count, $t[0].Sum, [math]::Round($t[1].Sum, 1))
exit 0
