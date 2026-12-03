# pruebas-transferencia.ps1 - Listado y copia PC <-> celular (modulos 32 y 33), sin adb real.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.
. (Join-Path $Root 'src/32-transfer-listado.ps1')
. (Join-Path $Root 'src/33-transfer-copia.ps1')

$dirC = '/sdcard/Download/ScrcpyLanzador'
$tTr = Join-Path ([System.IO.Path]::GetTempPath()) ('scrcpy_transf_' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $tTr)

function Set-ExisteCel([string]$ruta, [bool]$si) {
    $v = 'NO'
    if ($si) { $v = 'SI' }
    $script:AdbMock["-s ABC123 shell test -e '$ruta' && echo SI || echo NO"] = $v + "`n"
}
$script:Llamadas = @()
$okPush = { param($a) $script:Llamadas += , @($a); '1 file pushed, 0 skipped.' }
$itemF = { param($n) [pscustomobject]@{ Origen = ('C:\datos\' + $n); Nombre = $n; Tipo = 'file' } }

# --- Rutas y listado ---
Check 'Test-RutaCelular: acepta absoluta con espacios; rechaza vacia, relativa, .. y control' {
    (Test-RutaCelular '/sdcard/Mis Fotos') -and (-not (Test-RutaCelular '')) -and (-not (Test-RutaCelular 'sdcard/x')) -and
    (-not (Test-RutaCelular '/sdcard/../data')) -and (-not (Test-RutaCelular "/sdcard/a`nb"))
}
Check 'ConvertTo-ShQuote escapa la comilla simple' { (ConvertTo-ShQuote "Mom's pic") -eq "'Mom'\''s pic'" }
Check 'Join-RutaCelular y Get-PadreCelular' {
    ((Join-RutaCelular '/sdcard/' 'a b') -eq '/sdcard/a b') -and ((Get-PadreCelular '/sdcard/Download/x') -eq '/sdcard/Download') -and
    ((Get-PadreCelular '/sdcard') -eq '/') -and ((Get-PadreCelular '/') -eq '/')
}
$lsMuestra = "total 24`r`ndrwxrwx--x 2 u0_a1 media_rw 4096 2024-03-05 10:30 Mis Fotos`r`n-rw-rw---- 1 u0_a1 media_rw 1048576 2024-03-05 10:31 foto 1.jpg`r`n-rw-rw---- 1 u0_a1 media_rw 7 2024-03-04 09:00 a.txt`r`nlrwxrwxrwx 1 root root 21 2024-01-01 00:00 enlace -> /storage/emulated/0`r`n"
Check 'ConvertFrom-LsCelular: tipos, tamanos, nombres con espacio, enlace sin destino, sin total, carpetas primero' {
    $e = @(ConvertFrom-LsCelular $lsMuestra)
    ($e.Count -eq 4) -and ($e[0].Nombre -eq 'enlace' -or $e[0].Tipo -ne 'file') -and ($e[-1].Nombre -eq 'foto 1.jpg') -and
    (($e | Where-Object Nombre -eq 'Mis Fotos').Tipo -eq 'dir') -and (($e | Where-Object Nombre -eq 'enlace').Tipo -eq 'link') -and
    (($e | Where-Object Nombre -eq 'foto 1.jpg').Tam -eq 1048576) -and (($e | Where-Object Nombre -eq 'a.txt').Fecha -eq '2024-03-04 09:00')
}
$script:AdbMock["-s ABC123 shell ls -lA '/sdcard/Download/'"] = $lsMuestra
$script:AdbMock["-s ABC123 shell ls -lA '/sdcard/vacia/'"] = ''
$script:AdbMock["-s ABC123 shell ls -lA '/sdcard/nada/'"] = "ls: /sdcard/nada/: No such file or directory`r`n"
Check 'Get-EntradasCelular: lista con la ruta terminada en barra (evita listar el enlace)' { @(Get-EntradasCelular 'ABC123' '/sdcard/Download').Count -eq 4 }
Check 'Get-EntradasCelular: carpeta vacia = 0 entradas sin error' { @(Get-EntradasCelular 'ABC123' '/sdcard/vacia').Count -eq 0 }
Check 'Get-EntradasCelular: ruta inexistente o invalida lanza error con la causa' {
    $m1 = ''; $m2 = ''
    try { [void](Get-EntradasCelular 'ABC123' '/sdcard/nada') } catch { $m1 = $_.Exception.Message }
    try { [void](Get-EntradasCelular 'ABC123' 'relativa') } catch { $m2 = $_.Exception.Message }
    ($m1 -match 'No such file') -and ($m2 -match 'no valida')
}
Check 'Get-EntradasPc: carpetas primero, tipos y tamano; ruta inexistente lanza error' {
    $r = Join-Path $tTr 'lista'
    [void](New-Item -ItemType Directory -Path (Join-Path $r 'Zeta'))
    [System.IO.File]::WriteAllText((Join-Path $r 'a.txt'), 'hola')
    $e = @(Get-EntradasPc $r)
    $m = ''
    try { [void](Get-EntradasPc (Join-Path $tTr 'noexiste')) } catch { $m = $_.Exception.Message }
    ($e.Count -eq 2) -and ($e[0].Nombre -eq 'Zeta') -and ($e[0].Tipo -eq 'dir') -and ($e[1].Tipo -eq 'file') -and ($e[1].Tam -eq 4) -and ($m -match 'No existe')
}
Check 'Get-CarpetaRecibidos cuelga de la base indicada' {
    (Get-CarpetaRecibidos 'C:\app') -eq (Join-Path (Join-Path 'C:\app' 'transferencias') 'recibidos')
}

# --- Nombres y comandos ---
Check 'Get-NombreAlterno: (2), (3), sin extension en carpetas y archivos con punto inicial' {
    $oc = @('foto.jpg', 'foto (2).jpg')
    $a = Get-NombreAlterno 'foto.jpg' { param($c) $oc -contains $c }
    $b = Get-NombreAlterno 'a.b' { param($c) $false } $true
    $d = Get-NombreAlterno '.bashrc' { param($c) $false }
    ($a -eq 'foto (3).jpg') -and ($b -eq 'a.b (2)') -and ($d -eq '.bashrc (2)')
}
Check 'Get-ComandoTransfer: Enviar archivo y carpeta (nueva o fusion)' {
    $f = (Get-ComandoTransfer 'ABC123' 'Enviar' 'C:\d\foto.jpg' $dirC 'foto.jpg' $false $false) -join '|'
    $n = (Get-ComandoTransfer 'ABC123' 'Enviar' 'C:\d\Fotos' $dirC 'Fotos' $true $false) -join '|'
    $m = (Get-ComandoTransfer 'ABC123' 'Enviar' 'C:\d\Fotos' $dirC 'Fotos' $true $true) -join '|'
    ($f -eq "-s|ABC123|push|C:\d\foto.jpg|$dirC/foto.jpg") -and ($n -eq "-s|ABC123|push|C:\d\Fotos|$dirC/Fotos") -and ($m -eq "-s|ABC123|push|C:\d\Fotos|$dirC")
}
Check 'Get-ComandoTransfer: Recibir (nueva y fusion) y errores de sentido o ruta' {
    $o = "$dirC/Fotos"
    $n = (Get-ComandoTransfer 'ABC123' 'Recibir' $o $tTr 'Fotos' $true $false) -join '|'
    $m = (Get-ComandoTransfer 'ABC123' 'Recibir' $o $tTr 'Fotos' $true $true) -join '|'
    $e1 = ''; $e2 = ''
    try { [void](Get-ComandoTransfer 'ABC123' 'Otro' $o $tTr 'x' $false $false) } catch { $e1 = $_.Exception.Message }
    try { [void](Get-ComandoTransfer 'ABC123' 'Recibir' '/sdcard/../x' $tTr 'x' $false $false) } catch { $e2 = $_.Exception.Message }
    ($n -eq ('-s|ABC123|pull|' + $o + '|' + (Join-Path $tTr 'Fotos'))) -and ($m -eq ('-s|ABC123|pull|' + $o + '|' + $tTr)) -and ($e1 -match 'Sentido') -and ($e2 -match 'no valida')
}

# --- Invoke-Transfer ---
Check 'Invoke-Transfer Enviar: sin conflicto copia todo, avisa progreso y crea la carpeta destino' {
    $script:Llamadas = @(); $script:Pg = @()
    $r = Invoke-Transfer -Id 'ABC123' -Sentido 'Enviar' -Items @((& $itemF 'a.txt'), (& $itemF 'b.txt')) -DirDestino $dirC -Ejecutar $okPush -Progreso { param($t) $script:Pg += $t }
    ($r.Hechos -eq 2) -and ($r.Omitidos -eq 0) -and ($r.Errores.Count -eq 0) -and (-not $r.Cancelado) -and ($script:Llamadas.Count -eq 2) -and
    (($script:Llamadas[0] -join '|') -eq "-s|ABC123|push|C:\datos\a.txt|$dirC/a.txt") -and ($script:Pg.Count -eq 2)
}
Check 'Conflicto: sin callback NO sobrescribe (omite)' {
    Set-ExisteCel "$dirC/x1.txt" $true
    $script:Llamadas = @()
    $r = Invoke-Transfer -Id 'ABC123' -Sentido 'Enviar' -Items @(& $itemF 'x1.txt') -DirDestino $dirC -Ejecutar $okPush
    ($r.Hechos -eq 0) -and ($r.Omitidos -eq 1) -and ($script:Llamadas.Count -eq 0)
}
Check 'Conflicto: Sobrescribir copia; la decision "a todos" pregunta una sola vez' {
    Set-ExisteCel "$dirC/x2.txt" $true; Set-ExisteCel "$dirC/x3.txt" $true
    $script:Llamadas = @(); $script:NCb = 0
    $cb = { param($c) $script:NCb++; [pscustomobject]@{ Accion = 'Sobrescribir'; Todos = $true } }
    $r = Invoke-Transfer -Id 'ABC123' -Sentido 'Enviar' -Items @((& $itemF 'x2.txt'), (& $itemF 'x3.txt')) -DirDestino $dirC -Ejecutar $okPush -Conflicto $cb
    ($r.Hechos -eq 2) -and ($script:NCb -eq 1) -and ($script:Llamadas.Count -eq 2)
}
Check 'Conflicto: Ambos conserva los dos (destino con sufijo (2))' {
    Set-ExisteCel "$dirC/x4.txt" $true; Set-ExisteCel "$dirC/x4 (2).txt" $false
    $script:Llamadas = @()
    $r = Invoke-Transfer -Id 'ABC123' -Sentido 'Enviar' -Items @(& $itemF 'x4.txt') -DirDestino $dirC -Ejecutar $okPush -Conflicto { param($c) 'Ambos' }
    ($r.Hechos -eq 1) -and (($script:Llamadas[0] -join '|') -eq "-s|ABC123|push|C:\datos\x4.txt|$dirC/x4 (2).txt")
}
Check 'Conflicto: Omitir no copia y sigue con el siguiente' {
    Set-ExisteCel "$dirC/x5.txt" $true; Set-ExisteCel "$dirC/x6.txt" $false
    $script:Llamadas = @()
    $r = Invoke-Transfer -Id 'ABC123' -Sentido 'Enviar' -Items @((& $itemF 'x5.txt'), (& $itemF 'x6.txt')) -DirDestino $dirC -Ejecutar $okPush -Conflicto { param($c) 'Omitir' }
    ($r.Omitidos -eq 1) -and ($r.Hechos -eq 1) -and ($script:Llamadas.Count -eq 1)
}
Check 'Conflicto: Cancelar detiene el lote y no toca los siguientes' {
    Set-ExisteCel "$dirC/x7.txt" $true; Set-ExisteCel "$dirC/x8.txt" $false
    $script:Llamadas = @()
    $r = Invoke-Transfer -Id 'ABC123' -Sentido 'Enviar' -Items @((& $itemF 'x7.txt'), (& $itemF 'x8.txt')) -DirDestino $dirC -Ejecutar $okPush -Conflicto { param($c) 'Cancelar' }
    $r.Cancelado -and ($r.Hechos -eq 0) -and ($script:Llamadas.Count -eq 0)
}
Check 'Invoke-Transfer: error de adb o excepcion se registra y el lote continua' {
    $script:Cnt = 0
    $ej = { param($a) $script:Cnt++; if ($script:Cnt -eq 1) { return 'adb: error: failed to copy file: Permission denied' }; if ($script:Cnt -eq 2) { throw 'boom' }; '1 file pushed, 0 skipped.' }
    $r = Invoke-Transfer -Id 'ABC123' -Sentido 'Enviar' -Items @((& $itemF 'e1.txt'), (& $itemF 'e2.txt'), (& $itemF 'e3.txt')) -DirDestino $dirC -Ejecutar $ej
    ($r.Hechos -eq 1) -and ($r.Errores.Count -eq 2) -and ($r.Errores[0] -match 'Permission denied') -and ($r.Errores[1] -match 'boom')
}
Check 'Invoke-Transfer: nombre con separador, sentido o destino invalidos' {
    $bad = [pscustomobject]@{ Origen = 'x'; Nombre = '..\evil'; Tipo = 'file' }
    $r = Invoke-Transfer -Id 'ABC123' -Sentido 'Enviar' -Items @($bad) -DirDestino $dirC -Ejecutar $okPush
    $m1 = ''; $m2 = ''
    try { [void](Invoke-Transfer -Id 'ABC123' -Sentido 'Raro' -Items @() -DirDestino $dirC) } catch { $m1 = $_.Exception.Message }
    try { [void](Invoke-Transfer -Id 'ABC123' -Sentido 'Enviar' -Items @() -DirDestino 'sdcard') } catch { $m2 = $_.Exception.Message }
    ($r.Errores.Count -eq 1) -and ($r.Hechos -eq 0) -and ($m1 -match 'Sentido') -and ($m2 -match 'no valida')
}
Check 'Invoke-Transfer Recibir: crea la carpeta del PC, conflicto local con Ambos y carpeta con fusion' {
    $dPc = Join-Path $tTr 'recibidos'
    [void](New-Item -ItemType Directory -Path $dPc)
    [System.IO.File]::WriteAllText((Join-Path $dPc 'f.txt'), 'viejo')
    [void](New-Item -ItemType Directory -Path (Join-Path $dPc 'Fotos'))
    $script:Llamadas = @()
    $ok2 = { param($a) $script:Llamadas += , @($a); '2 files pulled, 0 skipped.' }
    $its = @([pscustomobject]@{ Origen = "$dirC/f.txt"; Nombre = 'f.txt'; Tipo = 'file' }, [pscustomobject]@{ Origen = "$dirC/Fotos"; Nombre = 'Fotos'; Tipo = 'dir' })
    $cb = { param($c) if ($c.Tipo -eq 'dir') { 'Sobrescribir' } else { 'Ambos' } }
    $r = Invoke-Transfer -Id 'ABC123' -Sentido 'Recibir' -Items $its -DirDestino $dPc -Ejecutar $ok2 -Conflicto $cb
    $nuevo = Join-Path $tTr 'sub\nuevo'
    [void](Invoke-Transfer -Id 'ABC123' -Sentido 'Recibir' -Items @() -DirDestino $nuevo)
    ($r.Hechos -eq 2) -and (($script:Llamadas[0] -join '|') -eq ('-s|ABC123|pull|' + "$dirC/f.txt" + '|' + (Join-Path $dPc 'f (2).txt'))) -and
    (($script:Llamadas[1] -join '|') -eq ('-s|ABC123|pull|' + "$dirC/Fotos" + '|' + $dPc)) -and (Test-Path -LiteralPath $nuevo)
}
Remove-Item -LiteralPath $tTr -Recurse -Force -ErrorAction SilentlyContinue
