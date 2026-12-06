# Forma segura de escribir HANDOFF.md: valida que el contenido nuevo sea de este proyecto, guarda la version
# anterior en HANDOFF.md.bak (una sola copia) y reemplaza. Uso: pwsh tools/guardar-handoff.ps1 -Desde <archivo-nuevo>
# Si algo falla, HANDOFF.md queda intacto (salida 1).
param(
    [string]$Desde,
    [string]$Root = (Split-Path $PSScriptRoot -Parent),
    [string]$Proyecto
)
$handoff = Join-Path $Root 'HANDOFF.md'
if (-not $Desde) {
    Write-Host 'Uso: pwsh tools/guardar-handoff.ps1 -Desde <archivo-con-el-HANDOFF-nuevo>'
    Write-Host "La linea 1 del archivo nuevo debe ser '# HANDOFF <nombre de .proyecto>'. Normalmente lo corre la IA, no tu."
    exit 0
}
if (-not (Test-Path -LiteralPath $Desde)) { Write-Host "ERROR no existe $Desde" -ForegroundColor Red; exit 1 }
& (Join-Path $PSScriptRoot 'verificar-handoff.ps1') -Root $Root -Handoff $Desde -Proyecto $Proyecto
if ($LASTEXITCODE -ne 0) { Write-Host 'NO GUARDADO: HANDOFF.md intacto.' -ForegroundColor Red; exit 1 }
$n = @(Get-Content -LiteralPath $Desde).Count
if ($n -gt 30) { Write-Warning "HANDOFF tiene $n lineas (maximo 30)." }
$nuevo = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $Desde).Path)
if (Test-Path -LiteralPath $handoff) {
    if ([IO.File]::ReadAllText($handoff) -eq $nuevo) { Write-Host 'HANDOFF sin cambios.'; exit 0 }
    Copy-Item -LiteralPath $handoff -Destination "$handoff.bak" -Force
}
$tmp = "$handoff.tmp"
[IO.File]::WriteAllText($tmp, $nuevo)
Move-Item -LiteralPath $tmp -Destination $handoff -Force
Write-Host 'HANDOFF guardado (version anterior en HANDOFF.md.bak).' -ForegroundColor Green
exit 0
