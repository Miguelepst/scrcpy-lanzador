# pruebas-ftp-mover.ps1 - Mover/copiar dentro de un mismo panel FTP: motor 34 (PC real en temp, celular con adb falso) y orquestacion 71.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola. Va al final: redefine funciones de 49/68 con falsos.
. (Join-Path $Root 'src/32-transfer-listado.ps1')
. (Join-Path $Root 'src/33-transfer-copia.ps1')
. (Join-Path $Root 'src/34-transfer-gestion.ps1')
. (Join-Path $Root 'src/49-ftp-ui.ps1')
. (Join-Path $Root 'src/68-ftp-copia.ps1')
. (Join-Path $Root 'src/69-ftp-dialogos.ps1')
. (Join-Path $Root 'src/71-ftp-mover.ps1')
try { Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop } catch { }

# --- Falsos: adb que anota cada llamada, estado, seleccion, dispositivo y refresco ---
$script:AdbMock = @{}
$script:CallsM = @()
function Run-Adb([string[]]$a) {
    $script:CallsM += , @($a)
    $k = $a -join ' '
    if ($script:AdbMock.ContainsKey($k)) { return $script:AdbMock[$k] }
    return ''
}
$script:EstM = @()
function Set-Estado([string]$txt, [string]$tipo) { $script:EstM += , @($txt, $tipo) }
$script:DevM = [pscustomobject]@{ Id = 'ABC123' }
function Get-FtpDispositivo { return $script:DevM }
$script:SelM = @()
function Get-FtpSeleccionados([string]$lado) { return @($script:SelM) }
$script:RefM = @()
function Update-FtpPc { $script:RefM += 'pc'; return $true }
function Update-FtpCel { $script:RefM += 'cel'; return $true }
$script:CopiasM = 0
function Start-FtpCopia([string]$sentido, [object[]]$items, [string]$dirDestino) { $script:CopiasM++ }
$script:AsyncM = @()
function Invoke-AdbAsync([string[]]$a) { $script:AsyncM += , @($a); return '' }
$tp5 = [pscustomobject]@{ Enabled = $true }
$script:BeginM = 0
$form = [pscustomobject]@{}
Add-Member -InputObject $form -MemberType ScriptMethod -Name BeginInvoke -Value { param($d) $script:BeginM++ }

$tM = Join-Path ([System.IO.Path]::GetTempPath()) ('scrcpy_mover_' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path (Join-Path $tM 'dest') -Force)
[void](New-Item -ItemType Directory -Path (Join-Path $tM 'sub\hijo') -Force)
Set-Content -LiteralPath (Join-Path $tM 'a.txt') -Value 'orig'
Set-Content -LiteralPath (Join-Path $tM 'dest\a.txt') -Value 'dest'
Set-Content -LiteralPath (Join-Path $tM 'sub\in.txt') -Value 'dentro'
$script:FtpRutaPc = $tM

# --- Puras ---
Check 'Test-DestinoEnOrigen: igual o dentro si; hermano de nombre parecido no; PC sin mayusculas, celular con' {
    (Test-DestinoEnOrigen 'C:\x\a' 'C:\x\a' $true) -and (Test-DestinoEnOrigen 'C:\x\a' 'C:\x\a\b\c' $true) -and
    (Test-DestinoEnOrigen 'C:\x\A' 'c:\x\a\b' $true) -and -not (Test-DestinoEnOrigen 'C:\x\a' 'C:\x\ab' $true) -and
    (Test-DestinoEnOrigen '/sdcard/a' '/sdcard/a/b' $false) -and -not (Test-DestinoEnOrigen '/sdcard/a' '/sdcard/ab' $false) -and
    -not (Test-DestinoEnOrigen '/sdcard/A' '/sdcard/a/b' $false)
}
Check 'Get-FtpEfectoDrop: mismo panel Move; con Ctrl Copy; entre paneles y Explorador igual que antes' {
    ((Get-FtpEfectoDrop 'pc' 'pc') -eq 'Move') -and ((Get-FtpEfectoDrop 'cel' 'cel') -eq 'Move') -and
    ((Get-FtpEfectoDrop 'pc' 'pc' $true) -eq 'Copy') -and ((Get-FtpEfectoDrop 'cel' 'cel' $true) -eq 'Copy') -and
    ((Get-FtpEfectoDrop 'cel' 'pc') -eq 'Copy') -and ((Get-FtpEfectoDrop 'pc' 'explorador') -eq 'None') -and ((Get-FtpEfectoDrop 'pc' '') -eq 'None')
}
Check 'Get-FtpResumenMover: movidos, copiados, sin cambio, con error y nada hecho' {
    $a = Get-FtpResumenMover 'Move' 2 0 @()
    $b = Get-FtpResumenMover 'Copy' 1 1 @()
    $c = Get-FtpResumenMover 'Move' 0 0 @('x: Ya existe')
    $d = Get-FtpResumenMover 'Move' 0 1 @()
    ($a.Texto -eq 'Movidos 2') -and ($a.Tipo -eq 'ok') -and ($b.Texto -eq 'Copiados 1, sin cambio 1') -and
    ($c.Tipo -eq 'err') -and ($c.Texto -match 'x: Ya existe') -and ($d.Tipo -eq 'warn')
}

# --- Motor PC ---
Check 'Move-EntradaPc: mueve un archivo; si el nombre existe usa "a (2).txt" y no pisa' {
    $r = Move-EntradaPc (Join-Path $tM 'a.txt') (Join-Path $tM 'dest')
    (-not (Test-Path -LiteralPath (Join-Path $tM 'a.txt'))) -and ($r -eq (Join-Path $tM 'dest\a (2).txt')) -and
    ((Get-Content -LiteralPath $r -Raw).Trim() -eq 'orig') -and ((Get-Content -LiteralPath (Join-Path $tM 'dest\a.txt') -Raw).Trim() -eq 'dest')
}
Check 'Move-EntradaPc -Copiar: copia la carpeta con su contenido; en su propio padre queda "sub (2)"' {
    $r = Move-EntradaPc (Join-Path $tM 'sub') $tM -Copiar
    ($r -eq (Join-Path $tM 'sub (2)')) -and (Test-Path -LiteralPath (Join-Path $tM 'sub\in.txt')) -and
    (Test-Path -LiteralPath (Join-Path $tM 'sub (2)\in.txt')) -and (Test-Path -LiteralPath (Join-Path $tM 'sub (2)\hijo'))
}
Check 'Move-EntradaPc: mover a la carpeta donde ya esta no hace nada ($null)' {
    $r = Move-EntradaPc (Join-Path $tM 'sub') $tM
    ($null -eq $r) -and (Test-Path -LiteralPath (Join-Path $tM 'sub\in.txt'))
}
Check 'Move-EntradaPc: carpeta dentro de si misma, ruta protegida, origen o destino inexistente lanzan' {
    $e = @($false, $false, $false, $false, $false)
    try { [void](Move-EntradaPc (Join-Path $tM 'sub') (Join-Path $tM 'sub\hijo')) } catch { $e[0] = ($_.Exception.Message -match 'dentro de si misma') }
    try { [void](Move-EntradaPc (Join-Path $tM 'sub') (Join-Path $tM 'sub') -Copiar) } catch { $e[1] = ($_.Exception.Message -match 'dentro de si misma') }
    try { [void](Move-EntradaPc 'C:\Windows' (Join-Path $tM 'dest')) } catch { $e[2] = ($_.Exception.Message -match 'protegida') }
    try { [void](Move-EntradaPc (Join-Path $tM 'nada.txt') (Join-Path $tM 'dest')) } catch { $e[3] = ($_.Exception.Message -match 'No existe') }
    try { [void](Move-EntradaPc (Join-Path $tM 'sub') (Join-Path $tM 'no-hay')) } catch { $e[4] = ($_.Exception.Message -match 'Destino no valido') }
    ($e -notcontains $false) -and (Test-Path -LiteralPath (Join-Path $tM 'sub\in.txt'))
}

# --- Motor celular (adb falso) ---
$dM = '/sdcard/Download'
$script:AdbMock["-s ABC123 shell test -d '/sdcard/Download/Dest' && echo SI || echo NO"] = "SI`n"
$script:AdbMock["-s ABC123 shell test -d '/sdcard/Download' && echo SI || echo NO"] = "SI`n"
Check 'Move-EntradaCelular: manda mv con comillas a la carpeta destino' {
    $script:CallsM = @()
    $r = Move-EntradaCelular 'ABC123' "$dM/a b's.txt" "$dM/Dest" $false
    $c = @($script:CallsM | ForEach-Object { $_ -join ' ' })
    ($r -eq "$dM/Dest/a b's.txt") -and ($c -contains "-s ABC123 shell mv '/sdcard/Download/a b'\''s.txt' '/sdcard/Download/Dest/a b'\''s.txt'")
}
Check 'Move-EntradaCelular -Copiar: cp -r con nombre alterno si ya existe, sin pisar' {
    $script:AdbMock["-s ABC123 shell test -e '/sdcard/Download/Dest/Fotos' && echo SI || echo NO"] = "SI`n"
    $script:CallsM = @()
    $r = Move-EntradaCelular 'ABC123' "$dM/Fotos" "$dM/Dest" $true -Copiar
    $c = @($script:CallsM | ForEach-Object { $_ -join ' ' })
    ($r -eq "$dM/Dest/Fotos (2)") -and ($c -contains "-s ABC123 shell cp -r '/sdcard/Download/Fotos' '/sdcard/Download/Dest/Fotos (2)'") -and -not ($c -match ' mv ')
}
Check 'Move-EntradaCelular: copiar en su propia carpeta da "x (2).txt"; mover alli no llama a mv' {
    $script:AdbMock["-s ABC123 shell test -e '/sdcard/Download/x.txt' && echo SI || echo NO"] = "SI`n"
    $script:CallsM = @()
    $r1 = Move-EntradaCelular 'ABC123' "$dM/x.txt" $dM $false -Copiar
    $r2 = Move-EntradaCelular 'ABC123' "$dM/x.txt" $dM $false
    $c = @($script:CallsM | ForEach-Object { $_ -join ' ' })
    ($r1 -eq "$dM/x (2).txt") -and ($null -eq $r2) -and ($c -contains "-s ABC123 shell cp -r '/sdcard/Download/x.txt' '/sdcard/Download/x (2).txt'") -and -not ($c -match ' mv ')
}
Check 'Move-EntradaCelular: carpeta dentro de si misma y ruta protegida lanzan sin llamar a adb' {
    $script:CallsM = @()
    $e1 = $false
    $e2 = $false
    try { [void](Move-EntradaCelular 'ABC123' "$dM/Fotos" "$dM/Fotos/Sub" $true) } catch { $e1 = ($_.Exception.Message -match 'dentro de si misma') }
    try { [void](Move-EntradaCelular 'ABC123' '/sdcard' "$dM/Dest" $true) } catch { $e2 = ($_.Exception.Message -match 'protegida') }
    $e1 -and $e2 -and ($script:CallsM.Count -eq 0)
}
Check 'Move-EntradaCelular: destino inexistente, celular desconectado y fallo de mv lanzan' {
    $script:AdbMock["-s ABC123 shell test -d '/sdcard/Download/Nada' && echo SI || echo NO"] = "NO`n"
    $script:AdbMock["-s ABC123 shell test -d '/sdcard/Download/Off' && echo SI || echo NO"] = "error: device offline`n"
    $script:AdbMock["-s ABC123 shell mv '/sdcard/Download/p.txt' '/sdcard/Download/Dest/p.txt'"] = "mv: bad: Permission denied`n"
    $e = @($false, $false, $false)
    try { [void](Move-EntradaCelular 'ABC123' "$dM/p.txt" "$dM/Nada" $false) } catch { $e[0] = ($_.Exception.Message -match 'Destino no valido') }
    try { [void](Move-EntradaCelular 'ABC123' "$dM/p.txt" "$dM/Off" $false) } catch { $e[1] = ($_.Exception.Message -match 'Celular no disponible') }
    try { [void](Move-EntradaCelular 'ABC123' "$dM/p.txt" "$dM/Dest" $false) } catch { $e[2] = ($_.Exception.Message -match 'Permission denied') }
    $e -notcontains $false
}
Check 'Move-EntradaCelular: usa el ejecutor inyectado (async) para mv/cp' {
    $script:EjecM = @()
    $r = Move-EntradaCelular 'ABC123' "$dM/z.txt" "$dM/Dest" $false -Ejecutar { param($a) $script:EjecM += , @($a); return '' }
    ($r -eq "$dM/Dest/z.txt") -and ($script:EjecM.Count -eq 1) -and (($script:EjecM[0] -join ' ') -eq "-s ABC123 shell mv '/sdcard/Download/z.txt' '/sdcard/Download/Dest/z.txt'")
}

# --- Orquestacion 71 (con falsos) ---
Check 'Start-FtpMoverCopiar (pc, Move): mueve, refresca, informa y libera Ocupado y la pestana' {
    Set-Content -LiteralPath (Join-Path $tM 'm.txt') -Value 'm'
    $script:EstM = @(); $script:RefM = @(); $script:Ocupado = $false; $script:FtpCopiando = $false
    $it = @(New-FtpItemsCopia 'pc' $tM @([pscustomobject]@{ Nombre = 'm.txt'; Tipo = 'file' }))
    Start-FtpMoverCopiar 'pc' $it (Join-Path $tM 'dest') 'Move'
    $u = $script:EstM[$script:EstM.Count - 1]
    (Test-Path -LiteralPath (Join-Path $tM 'dest\m.txt')) -and -not (Test-Path -LiteralPath (Join-Path $tM 'm.txt')) -and
    ($u[0] -eq 'Movidos 1') -and ($u[1] -eq 'ok') -and ($script:RefM -contains 'pc') -and -not $script:Ocupado -and -not $script:FtpCopiando -and $tp5.Enabled
}
Check 'Start-FtpMoverCopiar: un error por item se informa y todo se libera; ocupado o sin celular no hace nada' {
    $script:EstM = @(); $script:Ocupado = $false
    $it = @(New-FtpItemsCopia 'pc' $tM @([pscustomobject]@{ Nombre = 'fantasma.txt'; Tipo = 'file' }))
    Start-FtpMoverCopiar 'pc' $it (Join-Path $tM 'dest') 'Move'
    $err = $script:EstM[$script:EstM.Count - 1]
    $script:EstM = @(); $script:Ocupado = $true
    Start-FtpMoverCopiar 'pc' $it (Join-Path $tM 'dest') 'Move'
    $ocu = $script:EstM[$script:EstM.Count - 1]
    $script:Ocupado = $false; $script:DevM = $null; $script:EstM = @(); $script:CallsM = @()
    $itc = @(New-FtpItemsCopia 'cel' $dM @([pscustomobject]@{ Nombre = 'q.txt'; Tipo = 'file' }))
    Start-FtpMoverCopiar 'cel' $itc "$dM/Dest" 'Move'
    $sin = $script:EstM[$script:EstM.Count - 1]
    $script:DevM = [pscustomobject]@{ Id = 'ABC123' }
    ($err[1] -eq 'err') -and ($err[0] -match 'fantasma.txt') -and ($ocu[1] -eq 'warn') -and ($sin[1] -eq 'warn') -and ($script:CallsM.Count -eq 0) -and $tp5.Enabled
}
Check 'Start-FtpMoverCopiar (cel): usa el ejecutor async de 68 y refresca el panel celular' {
    $script:AsyncM = @(); $script:RefM = @(); $script:Ocupado = $false
    $itc = @(New-FtpItemsCopia 'cel' $dM @([pscustomobject]@{ Nombre = 'q.txt'; Tipo = 'file' }))
    Start-FtpMoverCopiar 'cel' $itc "$dM/Dest" 'Move'
    ($script:AsyncM.Count -eq 1) -and (($script:AsyncM[0] -join ' ') -match "shell mv '/sdcard/Download/q.txt'") -and ($script:RefM -contains 'cel')
}
Check 'Set-FtpCortar + Invoke-FtpPegar: Ctrl+X marca Move; pegar en el mismo panel mueve y vacia el portapapeles' {
    Set-Content -LiteralPath (Join-Path $tM 'c.txt') -Value 'c'
    $script:SelM = @([pscustomobject]@{ Nombre = 'c.txt'; Tipo = 'file' })
    $script:FtpPortapapeles = $null
    Set-FtpCortar 'pc'
    $modo = $script:FtpPortapapeles.Modo
    $script:FtpRutaPc = Join-Path $tM 'dest'
    Invoke-FtpPegar 'pc'
    $script:FtpRutaPc = $tM
    ($modo -eq 'Move') -and (Test-Path -LiteralPath (Join-Path $tM 'dest\c.txt')) -and -not (Test-Path -LiteralPath (Join-Path $tM 'c.txt')) -and ($null -eq $script:FtpPortapapeles)
}
Check 'Set-FtpCortar sin seleccion no cambia el portapapeles; Ctrl+C queda en Copy' {
    $script:SelM = @()
    $script:FtpPortapapeles = @{ Lado = 'pc'; Items = @(); DevId = ''; Modo = 'Copy' }
    Set-FtpCortar 'pc'
    $a = $script:FtpPortapapeles.Modo
    $script:SelM = @([pscustomobject]@{ Nombre = 'k.txt'; Tipo = 'file' })
    Set-FtpPortapapeles 'pc'
    ($a -eq 'Copy') -and ($script:FtpPortapapeles.Modo -eq 'Copy')
}
Check 'Invoke-FtpPegar: un corte (Move) no se pega en el otro panel (PC <-> celular solo copia)' {
    $script:SelM = @([pscustomobject]@{ Nombre = 'k.txt'; Tipo = 'file' })
    $script:FtpPortapapeles = $null
    Set-FtpCortar 'pc'
    $script:EstM = @(); $script:CopiasM = 0
    Invoke-FtpPegar 'cel'
    $u = $script:EstM[$script:EstM.Count - 1]
    ($script:CopiasM -eq 0) -and ($u[1] -eq 'warn') -and ($u[0] -match 'no esta disponible') -and ($null -ne $script:FtpPortapapeles)
}
Check 'Invoke-FtpPegar: un Ctrl+C si se pega en el otro panel con la copia de 68' {
    $script:FtpPortapapeles = $null
    Set-FtpPortapapeles 'pc'
    $script:CopiasM = 0
    Invoke-FtpPegar 'cel'
    $script:CopiasM -eq 1
}
Check 'Receive-FtpDropMismo: sobre carpeta arma Move (Ctrl = Copy) y aplaza; sobre archivo o vacio avisa' {
    $script:SelM = @([pscustomobject]@{ Nombre = 'k.txt'; Tipo = 'file' })
    $dir = [pscustomobject]@{ Nombre = 'dest'; Tipo = 'dir' }
    $arc = [pscustomobject]@{ Nombre = 'k.txt'; Tipo = 'file' }
    $script:BeginM = 0
    Receive-FtpDropMismo 'pc' ([pscustomobject]@{ KeyState = 0 }) $dir
    $a = $script:FtpMoverPend
    Receive-FtpDropMismo 'pc' ([pscustomobject]@{ KeyState = 8 }) $dir
    $b = $script:FtpMoverPend
    $script:FtpMoverPend = $null; $script:EstM = @()
    Receive-FtpDropMismo 'pc' ([pscustomobject]@{ KeyState = 0 }) $arc
    Receive-FtpDropMismo 'pc' ([pscustomobject]@{ KeyState = 0 }) $null
    ($a.Modo -eq 'Move') -and ($b.Modo -eq 'Copy') -and ($a.Dir -eq (Join-Path $tM 'dest')) -and ($a.Items[0].Origen -eq (Join-Path $tM 'k.txt')) -and
    ($script:BeginM -eq 2) -and ($null -eq $script:FtpMoverPend) -and ($script:EstM.Count -eq 2)
}

Remove-Item -LiteralPath $tM -Recurse -Force -ErrorAction SilentlyContinue
