# pruebas-gestion.ps1 - Crear carpeta, borrar y renombrar (modulo 34) y su orquestacion en 49, sin GUI ni adb real.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.
. (Join-Path $Root 'src/32-transfer-listado.ps1')
. (Join-Path $Root 'src/33-transfer-copia.ps1')
. (Join-Path $Root 'src/34-transfer-gestion.ps1')
. (Join-Path $Root 'src/49-ftp-ui.ps1')
. (Join-Path $Root 'src/66-ftp-renombrar.ps1')

# adb falso que ademas anota cada llamada (para comprobar el comando exacto y que no se llame de mas)
$script:CallsG = @()
$origRunAdbG = ${function:Run-Adb}
function Run-Adb([string[]]$a) {
    $script:CallsG += , @($a)
    $k = $a -join ' '
    if ($script:AdbMock.ContainsKey($k)) { return $script:AdbMock[$k] }
    return ''
}
$script:EstG = @()
function Set-Estado([string]$txt, [string]$tipo) { $script:EstG += , @($txt, $tipo) }

$dirG = '/sdcard/Download'
$tG = Join-Path ([System.IO.Path]::GetTempPath()) ('scrcpy_gestion_' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $tG)

# --- Validaciones puras ---
Check 'Test-NombreEntrada: acepta nombres normales; rechaza vacio, .., separadores, : ? reservados, espacios y punto final' {
    (Test-NombreEntrada 'Fotos 2024') -and (Test-NombreEntrada "Mom's pics") -and (Test-NombreEntrada 'a.b') -and
    -not (Test-NombreEntrada '') -and -not (Test-NombreEntrada '..') -and -not (Test-NombreEntrada 'a/b') -and
    -not (Test-NombreEntrada 'a\b') -and -not (Test-NombreEntrada 'a:b') -and -not (Test-NombreEntrada 'x?') -and
    -not (Test-NombreEntrada 'CON') -and -not (Test-NombreEntrada 'nul.txt') -and -not (Test-NombreEntrada ' x') -and
    -not (Test-NombreEntrada 'x.')
}
Check 'Test-RutaCelularProtegida: raices y Android/data si; subcarpetas normales no' {
    $si = @('/', '/sdcard', '/sdcard/', '//sdcard//', '/data', '/storage/emulated/0', '/storage/1234-ABCD', '/sdcard/Android', '/sdcard/Android/data', '/storage/emulated/0/Android/obb')
    $no = @('/sdcard/Download', '/sdcard/Download/x', '/data/local/tmp', '/sdcard/Android/data/com.x')
    $r = $true
    foreach ($p in $si) { if (-not (Test-RutaCelularProtegida $p)) { $r = $false } }
    foreach ($p in $no) { if (Test-RutaCelularProtegida $p) { $r = $false } }
    $r
}
Check 'Test-RutaPcProtegida: unidad, Windows, Users y raiz de red si; carpeta de trabajo no' {
    (Test-RutaPcProtegida 'C:\') -and (Test-RutaPcProtegida 'C:') -and (Test-RutaPcProtegida 'C:\Windows') -and
    (Test-RutaPcProtegida 'C:\Users\') -and (Test-RutaPcProtegida '\\srv\share') -and -not (Test-RutaPcProtegida 'C:\Users\ana\Docs')
}

# --- PC ---
Check 'New-CarpetaPc: crea la carpeta, devuelve la ruta y no pisa una existente' {
    $r = New-CarpetaPc $tG 'Nueva uno'
    $dup = $false
    try { [void](New-CarpetaPc $tG 'Nueva uno') } catch { $dup = ($_.Exception.Message -match 'Ya existe') }
    (Test-Path -LiteralPath $r -PathType Container) -and $dup
}
Check 'New-CarpetaPc: rechaza nombre no valido y carpeta padre inexistente' {
    $a = $false
    $b = $false
    try { [void](New-CarpetaPc $tG 'a/b') } catch { $a = $true }
    try { [void](New-CarpetaPc (Join-Path $tG 'nada') 'x') } catch { $b = $true }
    $a -and $b
}
Check 'Remove-EntradaPc: entrega ruta y tipo al ejecutor; rechaza protegidas e inexistentes' {
    $f = Join-Path $tG 'x.txt'
    Set-Content -LiteralPath $f -Value 'x'
    $script:RecG = @()
    $fake = { param($r, $d) $script:RecG += , @($r, $d) }
    Remove-EntradaPc $f $fake
    Remove-EntradaPc (Join-Path $tG 'Nueva uno') $fake
    $p = $false
    $q = $false
    try { Remove-EntradaPc 'C:\Windows' $fake } catch { $p = $true }
    try { Remove-EntradaPc (Join-Path $tG 'no-existe') $fake } catch { $q = $true }
    ($script:RecG.Count -eq 2) -and ($script:RecG[0][0] -eq $f) -and (-not $script:RecG[0][1]) -and $script:RecG[1][1] -and $p -and $q
}

# --- Celular ---
Check 'New-CarpetaCelular: manda mkdir con la ruta entre comillas y devuelve la ruta' {
    $script:CallsG = @()
    $r = New-CarpetaCelular 'ABC123' $dirG "Mom's pics"
    $c = @($script:CallsG | ForEach-Object { $_ -join ' ' })
    ($r -eq "/sdcard/Download/Mom's pics") -and ($c -contains "-s ABC123 shell mkdir '/sdcard/Download/Mom'\''s pics'")
}
Check 'New-CarpetaCelular: si ya existe, mkdir falla o el nombre es malo, lanza' {
    $script:AdbMock["-s ABC123 shell test -e '/sdcard/Download/Existe' && echo SI || echo NO"] = "SI`n"
    $script:AdbMock["-s ABC123 shell mkdir '/sdcard/Download/SinPermiso'"] = "mkdir: '/sdcard/Download/SinPermiso': Permission denied`n"
    $e1 = $false
    $e2 = $false
    $e3 = $false
    try { [void](New-CarpetaCelular 'ABC123' $dirG 'Existe') } catch { $e1 = ($_.Exception.Message -match 'Ya existe') }
    try { [void](New-CarpetaCelular 'ABC123' $dirG 'SinPermiso') } catch { $e2 = ($_.Exception.Message -match 'Permission denied') }
    try { [void](New-CarpetaCelular 'ABC123' $dirG 'a/b') } catch { $e3 = $true }
    $e1 -and $e2 -and $e3
}
Check 'Remove-EntradaCelular: rm -rf con comillas y sin barra final' {
    $script:CallsG = @()
    Remove-EntradaCelular 'ABC123' '/sdcard/Download/a b/'
    Remove-EntradaCelular 'ABC123' "/sdcard/Download/Mom's"
    $c = @($script:CallsG | ForEach-Object { $_ -join ' ' })
    ($c -contains "-s ABC123 shell rm -rf '/sdcard/Download/a b'") -and ($c -contains "-s ABC123 shell rm -rf '/sdcard/Download/Mom'\''s'")
}
Check 'Remove-EntradaCelular: rutas protegidas o invalidas no llegan a adb' {
    $script:CallsG = @()
    $n = 0
    foreach ($r in @('/', '/sdcard', '/sdcard/', '/storage/emulated/0', '/sdcard/Android/data', 'sdcard/x', '/sdcard/../data')) {
        try { Remove-EntradaCelular 'ABC123' $r } catch { $n++ }
    }
    ($n -eq 7) -and (@($script:CallsG).Count -eq 0)
}
Check 'Remove-EntradaCelular: el error del celular se propaga' {
    $script:AdbMock["-s ABC123 shell rm -rf '/sdcard/Download/Bloqueado'"] = "rm: '/sdcard/Download/Bloqueado': Permission denied`n"
    $e = $false
    try { Remove-EntradaCelular 'ABC123' '/sdcard/Download/Bloqueado' } catch { $e = ($_.Exception.Message -match 'Permission denied') }
    $e
}

# --- Orquestacion (49) ---
Check 'Get-FtpMensajeBorrar: Papelera, permanente y celular; lista 5 nombres y resume el resto' {
    $uno = @([pscustomobject]@{ Nombre = 'a.txt' })
    $siete = @(1..7 | ForEach-Object { [pscustomobject]@{ Nombre = ('f' + $_) } })
    $m1 = Get-FtpMensajeBorrar $uno 'Papelera'
    $m2 = Get-FtpMensajeBorrar $uno 'Permanente'
    $m3 = Get-FtpMensajeBorrar $siete 'Celular'
    ($m1 -match 'Papelera 1 elemento\?') -and ($m1 -match '- a\.txt') -and ($m2 -match 'NO se puede deshacer') -and ($m2 -match 'del PC') -and
    ($m3 -match 'del celular') -and ($m3 -match '7 elementos') -and ($m3 -match '- f5') -and ($m3 -notmatch '- f6') -and ($m3 -match '\.\.\. y 2 mas')
}
Check 'Get-FtpSeleccionados: devuelve las entradas (Tag) del panel pedido' {
    $script:lvFtpPc = [pscustomobject]@{ SelectedItems = @([pscustomobject]@{ Tag = [pscustomobject]@{ Nombre = 'p1' } }) }
    $script:lvFtpCel = [pscustomobject]@{ SelectedItems = @(
        [pscustomobject]@{ Tag = [pscustomobject]@{ Nombre = 'c1' } },
        [pscustomobject]@{ Tag = [pscustomobject]@{ Nombre = 'c2' } }) }
    $a = @(Get-FtpSeleccionados 'pc')
    $b = @(Get-FtpSeleccionados 'cel')
    ($a.Count -eq 1) -and ($a[0].Nombre -eq 'p1') -and ($b.Count -eq 2) -and ($b[1].Nombre -eq 'c2')
}
Check 'Remove-FtpSeleccion (celular): cuenta hechos y errores, refresca una vez y avisa con error' {
    $script:SelFake = @([pscustomobject]@{ Id = 'ABC123'; Estado = 'device'; Modelo = 'T' })
    $script:FtpRutaCel = $dirG
    $script:lvFtpCel = [pscustomobject]@{ SelectedItems = @(
        [pscustomobject]@{ Tag = [pscustomobject]@{ Nombre = 'ok1' } },
        [pscustomobject]@{ Tag = [pscustomobject]@{ Nombre = 'Bloqueado' } }) }
    $script:Refrescos = 0
    function Update-FtpCel { $script:Refrescos++; return $true }
    $script:EstG = @()
    Remove-FtpSeleccion 'cel'
    $u = $script:EstG[-1]
    ($script:Refrescos -eq 1) -and ($u[1] -eq 'err') -and ($u[0] -match 'Borrados 1') -and ($u[0] -match 'error 1')
}
Check 'Remove-FtpSeleccion (PC): borra cada entrada dentro de la ruta del panel y avisa' {
    $script:FtpRutaPc = 'C:\datos'
    $script:lvFtpPc = [pscustomobject]@{ SelectedItems = @(
        [pscustomobject]@{ Tag = [pscustomobject]@{ Nombre = 'a.txt' } },
        [pscustomobject]@{ Tag = [pscustomobject]@{ Nombre = 'b' } }) }
    $script:Borrados = @()
    function Remove-EntradaPc([string]$ruta, [scriptblock]$Enviar = $null) { $script:Borrados += $ruta }
    function Update-FtpPc { return $true }
    $script:EstG = @()
    Remove-FtpSeleccion 'pc'
    ($script:Borrados.Count -eq 2) -and ($script:Borrados[0] -eq (Join-Path 'C:\datos' 'a.txt')) -and ($script:EstG[-1][0] -match 'Borrados 2') -and ($script:EstG[-1][1] -eq 'ok')
}
Check 'New-FtpCarpeta: nombre no valido y celular sin dispositivo avisan sin tocar adb' {
    $script:EstG = @()
    $script:CallsG = @()
    $a = New-FtpCarpeta 'pc' 'a/b'
    $script:SelFake = @()
    $b = New-FtpCarpeta 'cel' 'Nueva'
    (-not $a) -and (-not $b) -and ($script:EstG.Count -eq 2) -and ($script:EstG[0][1] -eq 'warn') -and (@($script:CallsG).Count -eq 0)
}
Check 'New-FtpCarpeta (PC): recorta el nombre, crea en la ruta del panel y refresca' {
    $script:FtpRutaPc = $tG
    $script:Refrescos = 0
    function Update-FtpPc { $script:Refrescos++; return $true }
    $script:EstG = @()
    $ok = New-FtpCarpeta 'pc' '  Desde panel  '
    $ok -and (Test-Path -LiteralPath (Join-Path $tG 'Desde panel') -PathType Container) -and ($script:Refrescos -eq 1) -and ($script:EstG[-1][0] -match 'Carpeta creada')
}

# --- Renombrar (34 y 49) ---
Check 'Rename-EntradaPc: renombra, no pisa un nombre existente, permite solo mayusculas y rechaza malos nombres/inexistentes' {
    $a = Join-Path $tG 'ren-a.txt'
    Set-Content -LiteralPath $a -Value 'a'
    Set-Content -LiteralPath (Join-Path $tG 'ren-b.txt') -Value 'b'
    $r = Rename-EntradaPc $tG 'ren-a.txt' 'ren-c.txt'
    $dup = $false
    $mal = $false
    $nox = $false
    try { [void](Rename-EntradaPc $tG 'ren-c.txt' 'ren-b.txt') } catch { $dup = ($_.Exception.Message -match 'Ya existe') }
    try { [void](Rename-EntradaPc $tG 'ren-c.txt' 'a/b') } catch { $mal = $true }
    try { [void](Rename-EntradaPc $tG 'no-hay.txt' 'otro.txt') } catch { $nox = ($_.Exception.Message -match 'No existe') }
    [void](Rename-EntradaPc $tG 'ren-c.txt' 'REN-C.txt')
    $nombres = @(Get-ChildItem -LiteralPath $tG -File | ForEach-Object { $_.Name })
    ($r -eq (Join-Path $tG 'ren-c.txt')) -and $dup -and $mal -and $nox -and ($nombres -ccontains 'REN-C.txt') -and ($nombres -contains 'ren-b.txt') -and -not ($nombres -contains 'ren-a.txt')
}
Check 'Rename-EntradaPc: una ruta protegida no se renombra' {
    $e = $false
    try { [void](Rename-EntradaPc 'C:\' 'Windows' 'Otro') } catch { $e = ($_.Exception.Message -match 'protegida') }
    $e
}
Check 'Rename-EntradaCelular: manda mv con ambas rutas entre comillas y devuelve la ruta nueva' {
    $script:CallsG = @()
    $r = Rename-EntradaCelular 'ABC123' $dirG 'a b' "Mom's"
    $c = @($script:CallsG | ForEach-Object { $_ -join ' ' })
    ($r -eq "/sdcard/Download/Mom's") -and ($c -contains "-s ABC123 shell mv '/sdcard/Download/a b' '/sdcard/Download/Mom'\''s'")
}
Check 'Rename-EntradaCelular: nombre existente, nombre malo o ruta protegida no llegan a mv; el error de mv se propaga' {
    $script:AdbMock["-s ABC123 shell test -e '/sdcard/Download/Ocupado' && echo SI || echo NO"] = "SI`n"
    $script:AdbMock["-s ABC123 shell mv '/sdcard/Download/x' '/sdcard/Download/SinPermiso'"] = "mv: '/sdcard/Download/x': Permission denied`n"
    $script:CallsG = @()
    $e1 = $false
    $e2 = $false
    $e3 = $false
    $e4 = $false
    try { [void](Rename-EntradaCelular 'ABC123' $dirG 'x' 'Ocupado') } catch { $e1 = ($_.Exception.Message -match 'Ya existe') }
    try { [void](Rename-EntradaCelular 'ABC123' $dirG 'x' 'a/b') } catch { $e2 = $true }
    try { [void](Rename-EntradaCelular 'ABC123' '/sdcard' 'Android' 'Otro') } catch { $e3 = ($_.Exception.Message -match 'protegida') }
    $sinMv = -not (@($script:CallsG | ForEach-Object { $_ -join ' ' }) -match ' mv ')
    try { [void](Rename-EntradaCelular 'ABC123' $dirG 'x' 'SinPermiso') } catch { $e4 = ($_.Exception.Message -match 'Permission denied') }
    $e1 -and $e2 -and $e3 -and $sinMv -and $e4
}
Check 'Rename-FtpItem: vacio, mismo nombre, nombre malo y ocupado no tocan el motor' {
    $script:EstG = @()
    $script:CallsG = @()
    $e = [pscustomobject]@{ Nombre = 'x.txt' }
    $script:Ocupado = $false
    $a = Rename-FtpItem 'pc' $e '   '
    $b = Rename-FtpItem 'pc' $e 'x.txt'
    $c = Rename-FtpItem 'pc' $e 'a/b'
    $script:Ocupado = $true
    $d = Rename-FtpItem 'pc' $e 'y.txt'
    $script:Ocupado = $false
    (-not ($a -or $b -or $c -or $d)) -and ($script:EstG.Count -eq 2) -and ($script:EstG[0][1] -eq 'warn') -and (@($script:CallsG).Count -eq 0)
}
Check 'Rename-FtpItem (PC): recorta el nombre, renombra en la ruta del panel y refresca; un duplicado avisa con error' {
    Set-Content -LiteralPath (Join-Path $tG 'p1.txt') -Value '1'
    Set-Content -LiteralPath (Join-Path $tG 'p2.txt') -Value '2'
    $script:FtpRutaPc = $tG
    $script:Refrescos = 0
    function Update-FtpPc { $script:Refrescos++; return $true }
    $script:EstG = @()
    $ok = Rename-FtpItem 'pc' ([pscustomobject]@{ Nombre = 'p1.txt' }) '  p3.txt  '
    $okEst = $script:EstG[-1][0]
    $dup = Rename-FtpItem 'pc' ([pscustomobject]@{ Nombre = 'p2.txt' }) 'p3.txt'
    $ok -and (Test-Path -LiteralPath (Join-Path $tG 'p3.txt')) -and ($script:Refrescos -eq 1) -and ($okEst -match 'Renombrado') -and (-not $dup) -and ($script:EstG[-1][1] -eq 'err') -and ($script:EstG[-1][0] -match 'Ya existe')
}
Check 'Rename-FtpItem (celular): sin dispositivo avisa; con dispositivo usa la ruta del panel y refresca una vez' {
    $script:FtpRutaCel = $dirG
    $script:Refrescos = 0
    function Update-FtpCel { $script:Refrescos++; return $true }
    $script:EstG = @()
    $script:CallsG = @()
    $script:SelFake = @()
    $a = Rename-FtpItem 'cel' ([pscustomobject]@{ Nombre = 'f' }) 'g'
    $sinAdb = (@($script:CallsG).Count -eq 0) -and ($script:EstG[-1][1] -eq 'warn')
    $script:SelFake = @([pscustomobject]@{ Id = 'ABC123'; Estado = 'device'; Modelo = 'T' })
    $b = Rename-FtpItem 'cel' ([pscustomobject]@{ Nombre = 'f' }) 'g'
    $c = @($script:CallsG | ForEach-Object { $_ -join ' ' })
    (-not $a) -and $sinAdb -and $b -and ($script:Refrescos -eq 1) -and ($c -contains "-s ABC123 shell mv '/sdcard/Download/f' '/sdcard/Download/g'")
}

Remove-Item -LiteralPath $tG -Recurse -Force -ErrorAction SilentlyContinue
${function:Run-Adb} = $origRunAdbG
