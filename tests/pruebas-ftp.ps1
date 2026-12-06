# pruebas-ftp.ps1 - Partes puras de la pestana FTP (modulo 49), sin GUI ni adb real.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.
. (Join-Path $Root 'src/32-transfer-listado.ps1')
. (Join-Path $Root 'src/49-ftp-ui.ps1')
. (Join-Path $Root 'src/32b-tamanos.ps1')
. (Join-Path $Root 'src/51-ftp-orden.ps1')

Check 'Format-Tam: bytes, KB, MB, GB y decimal' {
    ((Format-Tam 0) -eq '0 B') -and ((Format-Tam 1023) -eq '1023 B') -and ((Format-Tam 1024) -eq '1 KB') -and
    ((Format-Tam 1572864) -eq '1.5 MB') -and ((Format-Tam 1073741824) -eq '1 GB')
}
Check 'Get-PadrePc: sube un nivel, llega a la raiz y ahi devuelve $null' {
    ((Get-PadrePc 'C:\Users\ana') -eq 'C:\Users') -and ((Get-PadrePc 'C:\Users') -eq 'C:\') -and
    ($null -eq (Get-PadrePc 'C:\')) -and ($null -eq (Get-PadrePc 'C:'))
}
Check 'Get-PadrePc: tolera barra final' { (Get-PadrePc 'C:\Users\ana\') -eq 'C:\Users' }

function Get-Seleccion { return @($script:SelFake) }
Check 'Get-FtpDispositivo: sin seleccion devuelve $null' { $script:SelFake = @(); $null -eq (Get-FtpDispositivo) }
Check 'Get-FtpDispositivo: ignora los que no estan listos y toma el primero listo' {
    $script:SelFake = @(
        [pscustomobject]@{ Id = 'X1'; Estado = 'unauthorized' },
        [pscustomobject]@{ Id = 'ABC123'; Estado = 'device' },
        [pscustomobject]@{ Id = 'Z9'; Estado = 'device' })
    (Get-FtpDispositivo).Id -eq 'ABC123'
}

Check 'Go-FtpHome: PC va al perfil del usuario y celular a /sdcard' {
    $script:HomeCalls = @()
    function Go-FtpRuta([string]$lado, [string]$ruta) { $script:HomeCalls += , @($lado, $ruta) }
    Go-FtpHome 'pc'
    Go-FtpHome 'cel'
    ($script:HomeCalls[0][0] -eq 'pc') -and ($script:HomeCalls[0][1] -eq [Environment]::GetFolderPath('UserProfile')) -and
    ($script:HomeCalls[1][0] -eq 'cel') -and ($script:HomeCalls[1][1] -eq '/sdcard')
}

$ftpMuestra = @(
    [pscustomobject]@{ Nombre = 'zeta'; Tipo = 'file'; Tam = 9; Fecha = '2026-01-02 10:00' },
    [pscustomobject]@{ Nombre = 'beta'; Tipo = 'dir'; Tam = $null; Fecha = '2026-01-01 10:00' },
    [pscustomobject]@{ Nombre = 'alfa'; Tipo = 'file'; Tam = 10; Fecha = '2026-01-03 10:00' })
Check 'Get-FtpOrdenado: carpetas primero y tamano numerico (9 antes de 10)' {
    $r = @(Get-FtpOrdenado $ftpMuestra 1 $true)
    ($r[0].Nombre -eq 'beta') -and ($r[1].Nombre -eq 'zeta') -and ($r[2].Nombre -eq 'alfa')
}
Check 'Get-FtpOrdenado: nombre descendente invierte solo dentro del grupo' {
    $r = @(Get-FtpOrdenado $ftpMuestra 0 $false)
    ($r[0].Nombre -eq 'beta') -and ($r[1].Nombre -eq 'zeta') -and ($r[2].Nombre -eq 'alfa')
}
Check 'Get-FtpOrdenado: fecha ascendente' {
    $r = @(Get-FtpOrdenado $ftpMuestra 2 $true)
    ($r[1].Nombre -eq 'zeta') -and ($r[2].Nombre -eq 'alfa')
}
Check 'Get-FtpTooltip: archivo con tipo, tamano exacto y fecha; carpeta sin tamano' {
    $f = Get-FtpTooltip $ftpMuestra[2]
    $d = Get-FtpTooltip $ftpMuestra[1]
    ($f -match 'Tipo: Archivo') -and ($f -match 'Tamano: 10 B \(10 bytes\)') -and ($f -match 'Fecha: 2026-01-03 10:00') -and
    ($d -match 'Tipo: Carpeta') -and ($d -match 'Tamano: ')
}

Check 'Get-FtpFiltrado: Carpetas deja solo carpetas; Todos deja todo' {
    ((@(Get-FtpFiltrado $ftpMuestra 'Carpetas')).Count -eq 1) -and ((@(Get-FtpFiltrado $ftpMuestra 'Todos')).Count -eq 3)
}
Check 'Get-FtpOrdenado: columna Size ordena archivos por tamano y carpetas primero' {
    $r = @(Get-FtpOrdenado $ftpMuestra 4 $true 'pc')
    ($r[0].Nombre -eq 'beta') -and ($r[1].Nombre -eq 'zeta') -and ($r[2].Nombre -eq 'alfa')
}
Check 'ConvertFrom-DuCelular: convierte KB a bytes y falla si el codigo no es 0' {
    $a = ConvertFrom-DuCelular "12`t/sdcard/x/" 0
    $b = ConvertFrom-DuCelular "12`t/sdcard/x/" 1
    ($a.Estado -eq 'ok') -and ($a.Bytes -eq 12288) -and ($b.Estado -eq 'error')
}
Check 'Get-TamanoPc: suma archivos de subcarpetas y respeta el tope' {
    $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('ftptam-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path (Join-Path $dir 'sub') -Force | Out-Null
    [IO.File]::WriteAllBytes((Join-Path $dir 'a.bin'), [byte[]](1, 2))
    [IO.File]::WriteAllBytes((Join-Path $dir 'sub\b.bin'), [byte[]](1, 2, 3))
    $ok = Get-TamanoPc $dir
    $tope = Get-TamanoPc $dir 4
    Remove-Item -LiteralPath $dir -Recurse -Force
    ($ok.Estado -eq 'ok') -and ($ok.Bytes -eq 5) -and ($tope.Estado -eq 'tope') -and ($tope.Bytes -eq 4)
}
function Wait-TamPc($j) {
    $fin = [DateTime]::UtcNow.AddSeconds(10)
    while ([DateTime]::UtcNow -lt $fin) { $r = Read-TamanoPc $j; if ($null -ne $r) { return $r }; Start-Sleep -Milliseconds 50 }
    return $null
}
function New-TamDirPrueba {
    $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('ftptam-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path (Join-Path $dir 'sub') -Force | Out-Null
    [IO.File]::WriteAllBytes((Join-Path $dir 'a.bin'), [byte[]](1, 2))
    [IO.File]::WriteAllBytes((Join-Path $dir 'sub\b.bin'), [byte[]](1, 2, 3))
    return $dir
}
Check 'Start/Read-TamanoPc: segundo plano suma subcarpetas (ok)' {
    $dir = New-TamDirPrueba
    $r = Wait-TamPc (Start-TamanoPc $dir)
    Remove-Item -LiteralPath $dir -Recurse -Force
    ($r.Estado -eq 'ok') -and ($r.Bytes -eq 5)
}
Check 'Start/Read-TamanoPc: segundo plano respeta el tope' {
    $dir = New-TamDirPrueba
    $r = Wait-TamPc (Start-TamanoPc $dir 4)
    Remove-Item -LiteralPath $dir -Recurse -Force
    ($r.Estado -eq 'tope') -and ($r.Bytes -eq 4)
}
Check 'Start/Read-TamanoPc: segundo plano respeta el limite de tiempo' {
    $dir = New-TamDirPrueba
    $r = Wait-TamPc (Start-TamanoPc $dir ([int64]1GB) ([int]-1))
    Remove-Item -LiteralPath $dir -Recurse -Force
    $r.Estado -eq 'tiempo'
}
Check 'Start/Read-TamanoPc: segundo plano devuelve error si la carpeta no existe' {
    $r = Wait-TamPc (Start-TamanoPc (Join-Path ([System.IO.Path]::GetTempPath()) ('no-existe-' + [guid]::NewGuid().ToString('N'))))
    $r.Estado -eq 'error'
}
Check 'Read-TamanoPc: devuelve $null mientras corre y corta con tiempo pasado el limite + gracia' {
    $ps = [powershell]::Create()
    [void]$ps.AddScript('Start-Sleep -Seconds 30')
    $j = @{ Tipo = 'pc'; Ps = $ps; Asinc = $ps.BeginInvoke(); Inicio = [DateTime]::UtcNow; Limite = 8000 }
    $antes = Read-TamanoPc $j
    $j.Inicio = [DateTime]::UtcNow.AddSeconds(-20)
    $corte = Read-TamanoPc $j
    ($null -eq $antes) -and ($corte.Estado -eq 'tiempo')
}
