# Reescribe SOLO commit=, tag= y rama= (si existen) en la linea 'Estado git:' de HANDOFF.md (archivo local, ignorado por git).
# Lo llaman .githooks/post-commit, post-merge y post-rewrite. Nunca debe romper un commit: ante cualquier problema avisa y sale 0.
param(
    [string]$Handoff = (Join-Path (Split-Path $PSScriptRoot -Parent) 'HANDOFF.md'),
    [string]$Commit,
    [string]$Tag,
    [string]$Rama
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
$tmp = "$Handoff.tmp"
[IO.File]::WriteAllText($tmp, (($nuevo -join "`n") + "`n"))
Move-Item -LiteralPath $tmp -Destination $Handoff -Force
