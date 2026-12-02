#Requires -Version 7.0
# Resume los logs de scrcpy: una linea por evento (lanzado / cerrado con codigo y primer ERROR).
# Pensado para leer a mano o pasarselo a una IA en vez de los logs completos (mucho mas barato).
# Uso: pwsh -File tools/resumen-logs.ps1 [-Carpeta <logs>] [-Desde HH:mm] [-Max 30]
param(
    [string]$Carpeta = (Join-Path (Split-Path -Parent $PSScriptRoot) 'logs'),
    [string]$Desde = '00:00',
    [int]$Max = 30
)
$ErrorActionPreference = 'Stop'
$tool = Join-Path $Carpeta 'scrcpy_wifi_herramienta.log'
if (-not (Test-Path -LiteralPath $tool)) { Write-Output 'Sin scrcpy_wifi_herramienta.log en esa carpeta.'; exit 0 }
$eventos = New-Object System.Collections.Generic.List[string]
foreach ($ln in (Get-Content -LiteralPath $tool -Encoding UTF8)) {
    $m = [regex]::Match($ln, '^\d{4}-\d\d-\d\d (\d\d:\d\d:\d\d)  (.*)$')
    if (-not $m.Success) { continue }
    $h = $m.Groups[1].Value; $t = $m.Groups[2].Value
    if ([string]::CompareOrdinal($h, $Desde) -lt 0) { continue }
    if ($t -match '^Lanzado: scrcpy -s (\S+)') { $eventos.Add($h + ' lanzado  ' + $Matches[1]) }
    elseif ($t -match '^scrcpy cerrado: (.+?) codigo=(-?\d+) log=(.*)$') {
        $nombre = $Matches[1]; $cod = $Matches[2]; $logp = $Matches[3]; $err = '-'
        if ($logp -ne '') {
            $f = Join-Path $Carpeta (Split-Path -Leaf ($logp -replace '\\', '/'))
            if (Test-Path -LiteralPath $f) {
                $e = Select-String -LiteralPath $f -Pattern 'ERROR' -SimpleMatch -List | Select-Object -First 1
                if ($e) { $err = ($e.Line -replace '^.*ERROR:?\s*', '').Trim() }
            }
        }
        $eventos.Add($h + ' cerrado  ' + $nombre + ' | codigo=' + $cod + ' | ' + $err)
    }
    elseif ($t -match '^(Error al lanzar|No pude)') { $eventos.Add($h + ' aviso    ' + $t) }
}
if ($eventos.Count -eq 0) { Write-Output ('Sin eventos desde ' + $Desde + '.') }
else {
    foreach ($l in ($eventos | Select-Object -Last $Max)) { if ($l.Length -gt 160) { Write-Output $l.Substring(0, 160) } else { Write-Output $l } }
}
$pend = @(Get-ChildItem -LiteralPath $Carpeta -File | Where-Object { $_.Name -match '\.log\.(out|err)$' }).Count
if ($pend -gt 0) { Write-Output ('Pendientes sin unir: ' + $pend + ' archivo(s) .out/.err (sesion abierta o lanzador cerrado antes).') }
