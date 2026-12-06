# Prueba de tools/actualizar-handoff.ps1, verificar-handoff.ps1 y guardar-handoff.ps1 (identidad del proyecto, .bak, errores) y del cableado de los hooks. Salida 1 si algo falla.
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot -Parent
$script = Join-Path $raiz 'tools\actualizar-handoff.ps1'
$ver = Join-Path $raiz 'tools\verificar-handoff.ps1'
$gua = Join-Path $raiz 'tools\guardar-handoff.ps1'
$dir = Join-Path ([IO.Path]::GetTempPath()) ("handoff_" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir | Out-Null
$fallos = 0
function Check($ok, $msg) { if ($ok) { "OK    $msg" } else { "FALLO $msg"; $script:fallos++ } }
function Escribir($ruta, $txt) { [IO.File]::WriteAllText($ruta, $txt) }
try {
    $h = Join-Path $dir 'HANDOFF.md'
    Escribir $h "# HANDOFF demo`nEstado git: commit=ba9e404 tag=v0.1.0 remoto=origin arbol=limpio`nOtra linea commit=zzz`n"
    & $script -Handoff $h -Commit 'abc1234' -Tag 'v9.9.9' -Proyecto 'demo'
    $t = Get-Content -LiteralPath $h
    Check ($t[1] -eq 'Estado git: commit=abc1234 tag=v9.9.9 remoto=origin arbol=limpio') 'normal: actualiza commit y tag, conserva el resto'
    Check ($t[2] -eq 'Otra linea commit=zzz') 'normal: no toca otras lineas'
    Check ((Get-Content -LiteralPath "$h.bak")[1] -match 'commit=ba9e404') 'respaldo: queda HANDOFF.md.bak con la version anterior'
    $hr = Join-Path $dir 'rama.md'
    Escribir $hr "# HANDOFF demo`nEstado git: commit=aaa tag=v1 rama=feat/x remoto=origin`n"
    & $script -Handoff $hr -Commit 'bbb2222' -Tag 'v1' -Rama 'main' -Proyecto 'demo'
    Check ((Get-Content -LiteralPath $hr)[1] -eq 'Estado git: commit=bbb2222 tag=v1 rama=main remoto=origin') 'normal: actualiza rama= cuando la linea la tiene'
    foreach ($n in @('post-commit', 'post-merge', 'post-rewrite')) {
        $f = Join-Path (Join-Path $raiz '.githooks') $n
        $c = ''
        if (Test-Path -LiteralPath $f) { $c = Get-Content -LiteralPath $f -Raw }
        Check (($c -match '^#!/bin/sh') -and ($c -match 'actualizar-handoff\.ps1') -and ($c -notmatch "`r")) "hook: $n existe, llama al script y esta en LF"
    }
    $sin = Join-Path $dir 'sin.md'
    Escribir $sin "# HANDOFF demo`nsin linea de estado`n"
    & $script -Handoff $sin -Commit 'abc1234' -Tag 'v1' -Proyecto 'demo' 3>$null
    Check ((Get-Content -LiteralPath $sin -Raw) -eq "# HANDOFF demo`nsin linea de estado`n") 'error: sin linea Estado git deja el archivo intacto'
    & $script -Handoff (Join-Path $dir 'no-existe.md') -Commit 'abc1234' -Tag 'v1'
    Check ($LASTEXITCODE -ne 1) 'error: archivo ausente no rompe'

    # Identidad: raiz falsa con .proyecto = demo
    $r = Join-Path $dir 'repo'
    New-Item -ItemType Directory -Path (Join-Path $r 'docs') | Out-Null
    Escribir (Join-Path $r '.proyecto') "demo`n"
    $hr2 = Join-Path $r 'HANDOFF.md'
    $bueno = "# HANDOFF demo`nEstado git: commit=aaa tag=v1`nbueno`n"
    Escribir $hr2 $bueno
    & $ver -Root $r *> $null
    Check ($LASTEXITCODE -eq 0) 'identidad: encabezado correcto pasa'
    Escribir $hr2 "# HANDOFF otro`nEstado git: commit=aaa tag=v1`n"
    $out = & $ver -Root $r *>&1 | Out-String
    Check (($LASTEXITCODE -eq 1) -and ($out -match "pertenece a 'otro'")) 'identidad: HANDOFF de otro proyecto falla con mensaje claro'
    Escribir $hr2 "# HANDOFF (local, ignorado por git)`nEstado git: commit=aaa tag=v1`n"
    & $ver -Root $r *> $null
    Check ($LASTEXITCODE -eq 1) 'identidad: sin encabezado con nombre falla'
    Escribir $hr2 $bueno
    Escribir (Join-Path $r 'docs\ajeno.md') "# HANDOFF otro`nresto`n"
    & $ver -Root $r *> $null
    Check ($LASTEXITCODE -eq 1) 'identidad: archivo .md con HANDOFF de otro proyecto en el repo falla'
    Remove-Item -LiteralPath (Join-Path $r 'docs\ajeno.md')

    # guardar-handoff: valida, respalda y reemplaza
    $malo = Join-Path $dir 'nuevo-malo.md'
    Escribir $malo "# HANDOFF otro`nEstado git: commit=zzz`n"
    & $gua -Desde $malo -Root $r *> $null
    Check (($LASTEXITCODE -eq 1) -and ((Get-Content -LiteralPath $hr2 -Raw) -eq $bueno)) 'guardar: contenido ajeno se rechaza y HANDOFF queda intacto'
    Check (-not (Test-Path -LiteralPath "$hr2.bak")) 'guardar: rechazo no crea .bak'
    $ok = Join-Path $dir 'nuevo-ok.md'
    Escribir $ok "# HANDOFF demo`nEstado git: commit=bbb tag=v2`nnuevo`n"
    & $gua -Desde $ok -Root $r *> $null
    Check (($LASTEXITCODE -eq 0) -and ((Get-Content -LiteralPath $hr2)[2] -eq 'nuevo')) 'guardar: contenido propio reemplaza'
    Check ((Get-Content -LiteralPath "$hr2.bak" -Raw) -eq $bueno) 'guardar: .bak guarda la version anterior'

    # actualizar-handoff con HANDOFF ajeno: no toca nada
    $ajeno = "# HANDOFF otro`nEstado git: commit=aaa tag=v1`n"
    Escribir $hr2 $ajeno
    Remove-Item -LiteralPath "$hr2.bak"
    & $script -Handoff $hr2 -Commit 'ccc3333' -Tag 'v3' -Proyecto 'demo' 3>$null
    Check (((Get-Content -LiteralPath $hr2 -Raw) -eq $ajeno) -and (-not (Test-Path -LiteralPath "$hr2.bak"))) 'actualizar: HANDOFF ajeno queda intacto y sin .bak'
} finally { Remove-Item -LiteralPath $dir -Recurse -Force }
if ($fallos) { "FALLARON $fallos"; exit 1 }
'handoff: todo OK'
