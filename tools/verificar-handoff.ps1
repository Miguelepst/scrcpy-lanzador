# Comprueba que HANDOFF.md es de ESTE proyecto: linea 1 exacta '# HANDOFF <nombre de .proyecto>' y ningun
# otro .md del repo con encabezado de HANDOFF ajeno. Salida 0 = ok (o sin HANDOFF local), 1 = problema.
# Lo usan auditar.ps1, guardar-handoff.ps1 y actualizar-handoff.ps1.
param(
    [string]$Root = (Split-Path $PSScriptRoot -Parent),
    [string]$Handoff = (Join-Path $Root 'HANDOFF.md'),
    [string]$Proyecto,
    [switch]$SoloEncabezado   # no escanea otros .md del repo (lo usan los hooks)
)
if (-not $Proyecto) {
    $marca = Join-Path $Root '.proyecto'
    if (-not (Test-Path -LiteralPath $marca)) { Write-Host 'ERROR falta .proyecto (nombre del proyecto en una linea)' -ForegroundColor Red; exit 1 }
    $Proyecto = ("$(Get-Content -LiteralPath $marca -TotalCount 1)").Trim()
}
$errores = @()
$hFull = ''
if (Test-Path -LiteralPath $Handoff) {
    $hFull = (Resolve-Path -LiteralPath $Handoff).Path
    $l1 = ("$(Get-Content -LiteralPath $Handoff -TotalCount 1)").Trim()
    if ($l1 -ne "# HANDOFF $Proyecto") {
        if ($l1 -match '^# HANDOFF (\S+)') { $errores += "HANDOFF pertenece a '$($Matches[1])', este proyecto es '$Proyecto'" }
        else { $errores += "HANDOFF sin encabezado: la linea 1 debe ser '# HANDOFF $Proyecto'" }
    }
}
$archivos = @()
if (-not $SoloEncabezado) { $archivos = Get-ChildItem -LiteralPath $Root -Recurse -File -Filter '*.md' -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch '[\\/](\.git|dist|original)[\\/]' -and $_.FullName -ne $hFull } }
foreach ($f in $archivos) {
    $p = ("$(Get-Content -LiteralPath $f.FullName -TotalCount 1)").Trim()
    if ($p -match '^# HANDOFF (\S+)' -and $Matches[1] -ne $Proyecto) { $errores += "$($f.Name): encabezado de otro proyecto ('$($Matches[1])'); no pertenece a este repo" }
}
foreach ($e in $errores) { Write-Host "ERROR $e" -ForegroundColor Red }
if ($errores.Count) { exit 1 }
exit 0
