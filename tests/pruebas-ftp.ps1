# pruebas-ftp.ps1 - Partes puras de la pestana FTP (modulo 49), sin GUI ni adb real.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.
. (Join-Path $Root 'src/32-transfer-listado.ps1')
. (Join-Path $Root 'src/49-ftp-ui.ps1')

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
