# pruebas-ftp-copia.ps1 - Copia entre paneles FTP (modulo 68): partes puras y ejecutor async con un adb falso (pwsh).
# (69: partes puras de progreso y soltar sobre carpeta.)
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.
. (Join-Path $Root 'src/32-transfer-listado.ps1')
. (Join-Path $Root 'src/33-transfer-copia.ps1')
. (Join-Path $Root 'src/49-ftp-ui.ps1')
. (Join-Path $Root 'src/68-ftp-copia.ps1')
. (Join-Path $Root 'src/69-ftp-dialogos.ps1')

Check 'ConvertTo-ArgWin: simple, espacios, comillas, vacio, barra final y apostrofe' {
    ((ConvertTo-ArgWin 'push') -eq 'push') -and
    ((ConvertTo-ArgWin 'a b.txt') -eq '"a b.txt"') -and
    ((ConvertTo-ArgWin 'it''s') -eq 'it''s') -and
    ((ConvertTo-ArgWin '') -eq '""') -and
    ((ConvertTo-ArgWin 'C:\mi carpeta\') -eq '"C:\mi carpeta\\"') -and
    ((ConvertTo-ArgWin 'di"ce') -eq '"di\"ce"')
}
Check 'Get-FtpSentido: pc->cel Enviar, cel->pc Recibir, mismo panel o vacio $null' {
    ((Get-FtpSentido 'pc' 'cel') -eq 'Enviar') -and ((Get-FtpSentido 'cel' 'pc') -eq 'Recibir') -and
    ($null -eq (Get-FtpSentido 'pc' 'pc')) -and ($null -eq (Get-FtpSentido 'cel' 'cel')) -and ($null -eq (Get-FtpSentido '' 'pc'))
}
Check 'Get-FtpEfectoDrop: entre paneles Copy; Explorador solo a cel; mismo panel Move (71) y desconocido None' {
    ((Get-FtpEfectoDrop 'cel' 'pc') -eq 'Copy') -and ((Get-FtpEfectoDrop 'pc' 'cel') -eq 'Copy') -and
    ((Get-FtpEfectoDrop 'cel' 'explorador') -eq 'Copy') -and ((Get-FtpEfectoDrop 'pc' 'explorador') -eq 'None') -and
    ((Get-FtpEfectoDrop 'pc' 'pc') -eq 'Move') -and ((Get-FtpEfectoDrop 'cel' '') -eq 'None')
}
Check 'Get-FtpOrigenDrop: $null da vacio' { (Get-FtpOrigenDrop $null) -eq '' }
Check 'New-FtpItemsCopia: arma el Origen por lado (PC con Join-Path, celular con barras y apostrofe)' {
    $e = @([pscustomobject]@{ Nombre = 'foto 1.jpg'; Tipo = 'file' }, [pscustomobject]@{ Nombre = 'it''s'; Tipo = 'dir' })
    $c = @(New-FtpItemsCopia 'cel' '/sdcard/DCIM' $e)
    $p = @(New-FtpItemsCopia 'pc' 'C:\Users\ana' $e)
    ($c.Count -eq 2) -and ($c[0].Origen -eq '/sdcard/DCIM/foto 1.jpg') -and ($c[1].Origen -eq '/sdcard/DCIM/it''s') -and ($c[1].Tipo -eq 'dir') -and
    ($p[0].Origen -eq (Join-Path 'C:\Users\ana' 'foto 1.jpg'))
}
Check 'ConvertTo-FtpItemsPc: archivo y carpeta reales; omite lo que no existe' {
    $d = Join-Path ([System.IO.Path]::GetTempPath()) ('ftpc_' + [guid]::NewGuid().ToString('N'))
    [void](New-Item -ItemType Directory -Path (Join-Path $d 'sub carpeta') -Force)
    Set-Content -LiteralPath (Join-Path $d 'a b.txt') -Value 'x'
    $r = @(ConvertTo-FtpItemsPc @((Join-Path $d 'a b.txt'), (Join-Path $d 'sub carpeta'), (Join-Path $d 'no existe')))
    Remove-Item -LiteralPath $d -Recurse -Force
    ($r.Count -eq 2) -and ($r[0].Tipo -eq 'file') -and ($r[0].Nombre -eq 'a b.txt') -and ($r[1].Tipo -eq 'dir') -and ($r[1].Nombre -eq 'sub carpeta')
}
Check 'Get-FtpResumenCopia: ok, cancelado y con errores' {
    $a = Get-FtpResumenCopia ([pscustomobject]@{ Hechos = 2; Omitidos = 1; Errores = @(); Cancelado = $false })
    $b = Get-FtpResumenCopia ([pscustomobject]@{ Hechos = 1; Omitidos = 0; Errores = @(); Cancelado = $true })
    $c = Get-FtpResumenCopia ([pscustomobject]@{ Hechos = 0; Omitidos = 0; Errores = @('x.txt: fallo'); Cancelado = $false })
    ($a.Tipo -eq 'ok') -and ($a.Texto -eq 'Copiados 2, omitidos 1') -and ($b.Tipo -eq 'warn') -and ($c.Tipo -eq 'err') -and ($c.Texto -match 'x\.txt: fallo')
}
Check 'Get-FtpProgresoInfo: lee n, total y nombre (con dos puntos); otro texto da $null' {
    $a = Get-FtpProgresoInfo 'Transfiriendo 2 de 5: a b: c.txt'
    ($a.N -eq 2) -and ($a.Total -eq 5) -and ($a.Nombre -eq 'a b: c.txt') -and ($null -eq (Get-FtpProgresoInfo 'Listo')) -and ($null -eq (Get-FtpProgresoInfo ''))
}
Check 'Format-Duracion: m:ss, minutos sin tope de 59 y negativo = 0:00' {
    ((Format-Duracion 0) -eq '0:00') -and ((Format-Duracion 65.9) -eq '1:05') -and ((Format-Duracion 3599) -eq '59:59') -and ((Format-Duracion 3725) -eq '62:05') -and ((Format-Duracion -4) -eq '0:00')
}
Check 'Get-FtpDirDrop: sobre carpeta va dentro; archivo, enlace o vacio van a la abierta' {
    $dir = [pscustomobject]@{ Nombre = 'Fotos 1'; Tipo = 'dir' }
    $arc = [pscustomobject]@{ Nombre = 'a.txt'; Tipo = 'file' }
    $lnk = [pscustomobject]@{ Nombre = 'enl'; Tipo = 'link' }
    ((Get-FtpDirDrop 'cel' '/sdcard' $dir) -eq '/sdcard/Fotos 1') -and ((Get-FtpDirDrop 'pc' 'C:\Users\ana' $dir) -eq (Join-Path 'C:\Users\ana' 'Fotos 1')) -and
    ((Get-FtpDirDrop 'cel' '/sdcard' $arc) -eq '/sdcard') -and ((Get-FtpDirDrop 'cel' '/sdcard' $lnk) -eq '/sdcard') -and ((Get-FtpDirDrop 'pc' 'C:\x' $null) -eq 'C:\x')
}

# Ejecutor async: pwsh hace de adb falso (mismo contrato: devuelve el texto de stdout + stderr).
$script:AdbReal = $script:Adb
$script:Adb = (Get-Process -Id $PID).Path
Check 'Invoke-AdbAsync: devuelve stdout y respeta espacios, apostrofe y comillas en los argumentos' {
    $o = Invoke-AdbAsync @('-NoProfile', '-Command', 'Write-Output "it''s a file 1.txt: 1 file pushed"')
    $o -match 'it''s a file 1\.txt: 1 file pushed'
}
Check 'Invoke-AdbAsync: une stderr con stdout (adb escribe ahi errores y a veces el resumen)' {
    $o = Invoke-AdbAsync @('-NoProfile', '-Command', '[Console]::Error.WriteLine("adb: error: no devices/emulators found"); Write-Output "salida"')
    ($o -match 'adb: error: no devices/emulators found') -and ($o -match 'salida')
}
Check 'Invoke-Transfer + Invoke-AdbAsync: un adb que falla se cuenta como error, no como hecho' {
    $d = Join-Path ([System.IO.Path]::GetTempPath()) ('ftpc_' + [guid]::NewGuid().ToString('N'))
    $res = Invoke-Transfer -Id 'X' -Sentido Recibir -Items @([pscustomobject]@{ Origen = '/sdcard/a.txt'; Nombre = 'a.txt'; Tipo = 'file' }) -DirDestino $d -Ejecutar { param($a) Invoke-AdbAsync @('-NoProfile', '-Command', '[Console]::Error.WriteLine("adb: error: device offline")') }
    Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue
    ($res.Hechos -eq 0) -and (@($res.Errores).Count -eq 1)
}
$script:Adb = $script:AdbReal
