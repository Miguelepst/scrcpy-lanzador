# Prueba de tools/actualizar-handoff.ps1 (caso normal, rama y errores) y del cableado de los hooks. Salida 1 si algo falla.
$ErrorActionPreference = 'Stop'
$script = Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\actualizar-handoff.ps1'
$dir = Join-Path ([IO.Path]::GetTempPath()) ("handoff_" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir | Out-Null
$fallos = 0
function Check($ok, $msg) { if ($ok) { "OK    $msg" } else { "FALLO $msg"; $script:fallos++ } }
try {
    $h = Join-Path $dir 'HANDOFF.md'
    [IO.File]::WriteAllText($h, "# HANDOFF`nEstado git: commit=ba9e404 tag=v0.1.0 remoto=origin arbol=limpio`nOtra linea commit=zzz`n")
    & $script -Handoff $h -Commit 'abc1234' -Tag 'v9.9.9'
    $t = Get-Content -LiteralPath $h
    Check ($t[1] -eq 'Estado git: commit=abc1234 tag=v9.9.9 remoto=origin arbol=limpio') 'normal: actualiza commit y tag, conserva el resto'
    Check ($t[2] -eq 'Otra linea commit=zzz') 'normal: no toca otras lineas'
    $hr = Join-Path $dir 'rama.md'
    [IO.File]::WriteAllText($hr, "# HANDOFF`nEstado git: commit=aaa tag=v1 rama=feat/x remoto=origin`n")
    & $script -Handoff $hr -Commit 'bbb2222' -Tag 'v1' -Rama 'main'
    Check ((Get-Content -LiteralPath $hr)[1] -eq 'Estado git: commit=bbb2222 tag=v1 rama=main remoto=origin') 'normal: actualiza rama= cuando la linea la tiene'
    $raiz = Split-Path $PSScriptRoot -Parent
    foreach ($n in @('post-commit', 'post-merge', 'post-rewrite')) {
        $f = Join-Path (Join-Path $raiz '.githooks') $n
        $c = ''
        if (Test-Path -LiteralPath $f) { $c = Get-Content -LiteralPath $f -Raw }
        Check (($c -match '^#!/bin/sh') -and ($c -match 'actualizar-handoff\.ps1') -and ($c -notmatch "`r")) "hook: $n existe, llama al script y esta en LF"
    }
    $sin = Join-Path $dir 'sin.md'
    [IO.File]::WriteAllText($sin, "# HANDOFF`nsin linea de estado`n")
    & $script -Handoff $sin -Commit 'abc1234' -Tag 'v1' 3>$null
    Check ((Get-Content -LiteralPath $sin -Raw) -eq "# HANDOFF`nsin linea de estado`n") 'error: sin linea Estado git deja el archivo intacto'
    & $script -Handoff (Join-Path $dir 'no-existe.md') -Commit 'abc1234' -Tag 'v1'
    Check ($LASTEXITCODE -ne 1) 'error: archivo ausente no rompe'
} finally { Remove-Item -LiteralPath $dir -Recurse -Force }
if ($fallos) { "FALLARON $fallos"; exit 1 }
'handoff: todo OK'
