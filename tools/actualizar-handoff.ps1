# Reescribe SOLO commit= y tag= en la linea 'Estado git:' de HANDOFF.md (archivo local, ignorado por git).
# Lo llama .githooks/post-commit. Nunca debe romper un commit: ante cualquier problema avisa y sale 0.
param(
    [string]$Handoff = (Join-Path (Split-Path $PSScriptRoot -Parent) 'HANDOFF.md'),
    [string]$Commit,
    [string]$Tag
)
$repo = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path -LiteralPath $Handoff)) { exit 0 }   # sin HANDOFF local no hay nada que hacer
if (-not $Commit) { $Commit = ("$(git -C $repo log -1 --format=%h 2>$null)").Trim() }
if (-not $Tag) {
    $t = ("$(git -C $repo describe --tags --abbrev=0 2>$null)").Trim()
    $Tag = if ($t) { $t } else { 'ninguno' }
}
if (-not $Commit) { Write-Warning 'actualizar-handoff: no pude leer el commit; HANDOFF intacto.'; exit 0 }
$encontrada = $false
$nuevo = foreach ($l in (Get-Content -LiteralPath $Handoff)) {
    if ($l -match '^Estado git:') {
        $encontrada = $true
        $l = $l -replace 'commit=\S+', "commit=$Commit" -replace 'tag=\S+', "tag=$Tag"
    }
    $l
}
if (-not $encontrada) { Write-Warning "actualizar-handoff: falta la linea 'Estado git:'; HANDOFF intacto."; exit 0 }
$tmp = "$Handoff.tmp"
[IO.File]::WriteAllText($tmp, (($nuevo -join "`n") + "`n"))
Move-Item -LiteralPath $tmp -Destination $Handoff -Force
