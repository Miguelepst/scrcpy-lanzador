# Prueba de tools/indice-modulos.ps1: caso normal (tabla, capa, filtro) y error (sin src). Salida 1 si algo falla.
$ErrorActionPreference = 'Stop'
$tool = Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\indice-modulos.ps1'
$dir = Join-Path ([IO.Path]::GetTempPath()) ("indice_" + [guid]::NewGuid().ToString('N'))
$fallos = 0
function Check($ok, $msg) { if ($ok) { "OK    $msg" } else { "FALLO $msg"; $script:fallos++ } }
try {
    New-Item -ItemType Directory -Path (Join-Path $dir 'src') | Out-Null
    [IO.File]::WriteAllText((Join-Path $dir 'src\34-motor.ps1'), "# a`n# b`n")
    [IO.File]::WriteAllText((Join-Path $dir 'src\70-eventos.ps1'), "# c`n")
    $out = & pwsh -NoProfile -File $tool -Root $dir *>&1 | Out-String
    Check ($LASTEXITCODE -eq 0) 'normal: sale con 0'
    Check ($out -match '34-motor.ps1\s+2\s+\S+\s+motor/datos') 'normal: lineas y capa del motor'
    Check ($out -match '70-eventos.ps1\s+1\s+\S+\s+eventos') 'normal: capa de eventos'
    Check ($out -match 'Total: 2 modulos, 3 lineas') 'normal: total'
    $out = & pwsh -NoProfile -File $tool -Root $dir -Prefijo 70 *>&1 | Out-String
    Check (($out -match '70-eventos') -and ($out -notmatch '34-motor')) 'normal: filtro por prefijo'
    $out = & pwsh -NoProfile -File $tool -Root $dir -Prefijo 34,70 *>&1 | Out-String
    Check (($out -match '34-motor') -and ($out -match '70-eventos')) 'normal: lista con coma (34,70)'
    $out = & pwsh -NoProfile -File $tool -Root (Join-Path $dir 'nada') *>&1 | Out-String
    Check ($LASTEXITCODE -eq 1) 'error: sin src falla con 1'
} finally { Remove-Item -LiteralPath $dir -Recurse -Force }
if ($fallos) { "FALLARON $fallos"; exit 1 }
'indice-modulos: todo OK'
