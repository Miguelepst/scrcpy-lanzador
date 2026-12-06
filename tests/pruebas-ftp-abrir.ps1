# pruebas-ftp-abrir.ps1 - Abrir archivos con doble clic (modulos 33b y 72): partes puras y Open-ArchivoPc con ejecutores falsos.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola. Nunca lanza un programa real.
. (Join-Path $Root 'src/32-transfer-listado.ps1')
. (Join-Path $Root 'src/33-transfer-copia.ps1')
. (Join-Path $Root 'src/33b-abrir.ps1')
. (Join-Path $Root 'src/49-ftp-ui.ps1')
. (Join-Path $Root 'src/72-ftp-abrir.ps1')

function Set-Estado([string]$txt, [string]$tipo) { $script:EstA += , @($txt, $tipo) }
function Get-FtpDispositivo { return $null }
$script:EstA = @()
$dirA = Join-Path ([System.IO.Path]::GetTempPath()) ('scrcpy_abrir_' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $dirA -Force)
$txtA = Join-Path $dirA 'nota con espacios.txt'
$exeA = Join-Path $dirA 'programa.exe'
Set-Content -LiteralPath $txtA -Value 'hola'
Set-Content -LiteralPath $exeA -Value 'no'

Check 'Test-ArchivoAbrible: texto, imagen, video, audio y pdf si; sin extension tambien (Windows decide)' {
    $ok = $true
    foreach ($n in 'a.txt', 'foto.JPG', 'video.mp4', 'cancion.mp3', 'doc.pdf', 'LEEME') { if (-not (Test-ArchivoAbrible $n)) { $ok = $false } }
    $ok
}
Check 'Test-ArchivoAbrible: programas y scripts no (mayusculas, doble extension, punto o espacio final)' {
    $ok = $true
    foreach ($n in 'a.exe', 'A.BAT', 'x.ps1', 'foto.jpg.exe', 'x.exe.', 'x.exe ', 'a.cmd', 'a.vbs', 'a.msi', 'a.lnk', 'a.js', 'a.jar', 'a.dll', 'a.reg') { if (Test-ArchivoAbrible $n) { $ok = $false } }
    $ok
}
Check 'Test-ArchivoAbrible: nombre vacio o nulo no' {
    (-not (Test-ArchivoAbrible '')) -and (-not (Test-ArchivoAbrible $null))
}
Check 'Get-RutaTempAbrir: igual para lo mismo; distinta por celular y por carpeta; el archivo conserva su nombre' {
    $a = Get-RutaTempAbrir 'C:\t\abrir' 'S1' '/sdcard/DCIM/foto 1.jpg' 'foto 1.jpg'
    $b = Get-RutaTempAbrir 'C:\t\abrir' 'S1' '/sdcard/DCIM/foto 1.jpg' 'foto 1.jpg'
    $c = Get-RutaTempAbrir 'C:\t\abrir' 'S2' '/sdcard/DCIM/foto 1.jpg' 'foto 1.jpg'
    $d = Get-RutaTempAbrir 'C:\t\abrir' 'S1' '/sdcard/Pictures/foto 1.jpg' 'foto 1.jpg'
    ($a -eq $b) -and ($a -ne $c) -and ($a -ne $d) -and ($a -like 'C:\t\abrir\*\foto 1.jpg')
}
Check 'Test-ErrorSinAsociacion: Win32 1155 (directo o interno) si; otro error o nulo no' {
    $w = [System.ComponentModel.Win32Exception]::new(1155)
    $env = [System.InvalidOperationException]::new('envuelto', $w)
    (Test-ErrorSinAsociacion $w) -and (Test-ErrorSinAsociacion $env) -and
    (-not (Test-ErrorSinAsociacion ([System.ComponentModel.Win32Exception]::new(5)))) -and
    (-not (Test-ErrorSinAsociacion ([System.Exception]::new('otro')))) -and (-not (Test-ErrorSinAsociacion $null))
}
Check 'Get-TextoSinAsociacion: nombra la extension y explica Abrir con y Siempre' {
    $t = Get-TextoSinAsociacion 'dato.xyz'
    ($t -like '*.xyz*') -and ($t -like '*Abrir con*') -and ($t -like '*Siempre*')
}
Check 'Open-ArchivoPc: ok llama al ejecutor con la ruta exacta (con espacios) y no abre el dialogo Abrir con' {
    $script:LlamA = @(); $script:ConA = 0
    $r = Open-ArchivoPc $txtA -Ejecutar { param($p) $script:LlamA += $p } -AbrirCon { param($p) $script:ConA++ }
    ($r.Estado -eq 'ok') -and ($script:LlamA.Count -eq 1) -and ($script:LlamA[0] -eq $txtA) -and ($script:ConA -eq 0)
}
Check 'Open-ArchivoPc: un .exe existente queda bloqueado y no se ejecuta' {
    $script:LlamA = @()
    $r = Open-ArchivoPc $exeA -Ejecutar { param($p) $script:LlamA += $p } -AbrirCon { param($p) $script:LlamA += $p }
    ($r.Estado -eq 'bloqueado') -and ($script:LlamA.Count -eq 0) -and ($r.Mensaje -like '*seguridad*')
}
Check 'Open-ArchivoPc: archivo inexistente = error, sin ejecutar' {
    $script:LlamA = @()
    $r = Open-ArchivoPc (Join-Path $dirA 'no-existe.txt') -Ejecutar { param($p) $script:LlamA += $p }
    ($r.Estado -eq 'error') -and ($script:LlamA.Count -eq 0)
}
Check 'Open-ArchivoPc: sin programa asociado = aviso con instrucciones y abre el dialogo Abrir con' {
    $script:LlamA = @()
    $r = Open-ArchivoPc $txtA -Ejecutar { param($p) throw ([System.ComponentModel.Win32Exception]::new(1155)) } -AbrirCon { param($p) $script:LlamA += $p }
    ($r.Estado -eq 'sinprograma') -and ($r.Mensaje -like '*Abrir con*') -and ($script:LlamA.Count -eq 1) -and ($script:LlamA[0] -eq $txtA)
}
Check 'Open-ArchivoPc: otro fallo = error con la causa y sin dialogo Abrir con' {
    $script:LlamA = @()
    $r = Open-ArchivoPc $txtA -Ejecutar { param($p) throw 'disco roto' } -AbrirCon { param($p) $script:LlamA += $p }
    ($r.Estado -eq 'error') -and ($r.Mensaje -like '*disco roto*') -and ($script:LlamA.Count -eq 0)
}
Check 'Clear-TempAbrir: borra la carpeta de copias aunque tenga archivos de solo lectura' {
    $b = Join-Path (Join-Path $dirA 'scrcpy-lanzador') 'abrir'
    $f = Join-Path (Join-Path $b 'abc') 'v.mp4'
    [void](New-Item -ItemType Directory -Path (Split-Path -Parent $f) -Force)
    Set-Content -LiteralPath $f -Value 'x'
    (Get-Item -LiteralPath $f).IsReadOnly = $true
    Clear-TempAbrir $b
    -not (Test-Path -LiteralPath $b)
}
Check 'Clear-TempAbrir: no toca una carpeta que no sea scrcpy-lanzador\abrir ni acepta vacio' {
    $o = Join-Path $dirA 'otra'
    [void](New-Item -ItemType Directory -Path $o -Force)
    Clear-TempAbrir $o
    Clear-TempAbrir ''
    Test-Path -LiteralPath $o
}
Check 'Get-TipoAbrir y Test-ArchivoGrande: tipos de aviso y tope de 200 MB (el tope exacto no es grande)' {
    ((Get-TipoAbrir 'ok') -eq 'ok') -and ((Get-TipoAbrir 'error') -eq 'err') -and ((Get-TipoAbrir 'bloqueado') -eq 'warn') -and
    ((Get-TipoAbrir 'sinprograma') -eq 'warn') -and (Test-ArchivoGrande (201MB)) -and (-not (Test-ArchivoGrande (200MB))) -and (-not (Test-ArchivoGrande 0))
}
Check 'Open-FtpArchivo: .exe del PC bloqueado con aviso; celular sin dispositivo avisa y no baja nada' {
    $script:EstA = @()
    $script:FtpRutaPc = $dirA
    $script:Ocupado = $false; $script:FtpCopiando = $false
    Open-FtpArchivo 'pc' ([pscustomobject]@{ Nombre = 'programa.exe'; Tipo = 'file'; Tam = 2 })
    Open-FtpArchivo 'cel' ([pscustomobject]@{ Nombre = 'foto.jpg'; Tipo = 'file'; Tam = 2 })
    ($script:EstA.Count -eq 2) -and ($script:EstA[0][1] -eq 'warn') -and ($script:EstA[0][0] -like '*seguridad*') -and ($script:EstA[1][0] -like '*celular*')
}
Check 'Open-FtpItem: archivo va a Open-FtpArchivo, carpeta entra, enlace no hace nada' {
    $script:VistoA = @()
    function Open-FtpArchivo([string]$lado, $e) { $script:VistoA += ('abrir:' + $e.Nombre) }
    function Go-FtpRuta([string]$lado, [string]$ruta) { $script:VistoA += ('ir:' + $ruta) }
    $script:FtpRutaPc = 'C:\x'
    foreach ($t in @(@('f.txt', 'file'), @('carp', 'dir'), @('enl', 'link'))) {
        $global:lvFtpPc = [pscustomobject]@{ SelectedItems = @([pscustomobject]@{ Tag = [pscustomobject]@{ Nombre = $t[0]; Tipo = $t[1] } }) }
        Open-FtpItem 'pc'
    }
    (($script:VistoA -join ',') -eq 'abrir:f.txt,ir:C:\x\carp')
}
Remove-Item -LiteralPath $dirA -Recurse -Force -ErrorAction SilentlyContinue
