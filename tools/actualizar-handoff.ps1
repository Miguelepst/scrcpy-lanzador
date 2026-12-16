# Reescribe SOLO commit=, tag= y rama= (si existen) en la linea 'Estado git:' de HANDOFF.md (archivo local, ignorado por git).
# Si HANDOFF no es de este proyecto (tools/verificar-handoff.ps1) lo deja intacto; si cambia algo, guarda HANDOFF.md.bak.
# Lo llaman .githooks/post-commit, post-merge y post-rewrite. Nunca debe romper un commit: ante cualquier problema avisa y sale 0.
param(
    [string]$Handoff = (Join-Path (Split-Path $PSScriptRoot -Parent) 'HANDOFF.md'),
    [string]$Commit,
    [string]$Tag,
    [string]$Rama,
    [string]$Proyecto
)
$repo = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path -LiteralPath $Handoff)) { exit 0 }   # sin HANDOFF local no hay nada que hacer
if (-not $Commit) { $Commit = ("$(git -C $repo log -1 --format=%h 2>$null)").Trim() }
if (-not $Tag) {
    $t = ("$(git -C $repo describe --tags --abbrev=0 2>$null)").Trim()
    $Tag = if ($t) { $t } else { 'ninguno' }
}
if (-not $Rama) {
    $r = ("$(git -C $repo branch --show-current 2>$null)").Trim()
    $Rama = if ($r) { $r } else { 'detached' }
}
if (-not $Commit) { Write-Warning 'actualizar-handoff: no pude leer el commit; HANDOFF intacto.'; exit 0 }
$encontrada = $false
$nuevo = foreach ($l in (Get-Content -LiteralPath $Handoff)) {
    if ($l -match '^Estado git:') {
        $encontrada = $true
        $l = $l -replace 'commit=\S+', "commit=$Commit" -replace 'tag=\S+', "tag=$Tag" -replace 'rama=\S+', "rama=$Rama"
    }
    $l
}
if (-not $encontrada) { Write-Warning "actualizar-handoff: falta la linea 'Estado git:'; HANDOFF intacto."; exit 0 }
& (Join-Path $PSScriptRoot 'verificar-handoff.ps1') -Root $repo -Handoff $Handoff -Proyecto $Proyecto -SoloEncabezado *> $null
if ($LASTEXITCODE -ne 0) { Write-Warning 'actualizar-handoff: HANDOFF no es de este proyecto o falta su encabezado; intacto (corre tools/verificar-handoff.ps1).'; exit 0 }
$texto = ($nuevo -join "`n") + "`n"
if ([IO.File]::ReadAllText($Handoff) -eq $texto) { exit 0 }   # sin cambios: no tocar ni pisar el .bak
Copy-Item -LiteralPath $Handoff -Destination "$Handoff.bak" -Force
$tmp = "$Handoff.tmp"
[IO.File]::WriteAllText($tmp, $texto)
Move-Item -LiteralPath $tmp -Destination $Handoff -Force
Write-Host "HANDOFF actualizado: commit=$Commit tag=$Tag rama=$Rama" -ForegroundColor Green   # aviso visible; solo si hubo cambio
