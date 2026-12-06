# ============================================================
# Modulo 33b - Motor: abrir un archivo con el programa por defecto de Windows, sin GUI
# Funciones: Test-ArchivoAbrible (pura: rechaza programas y scripts), Get-RutaTempAbrir (pura),
# Test-ErrorSinAsociacion (pura), Get-TextoSinAsociacion (pura), Open-ArchivoPc, Clear-TempAbrir.
# Resultado de Open-ArchivoPc: @{Estado; Mensaje} con Estado = ok | bloqueado | sinprograma | error.
# ============================================================
$script:ExtBloqueadas = @(
    '.exe', '.com', '.scr', '.pif', '.bat', '.cmd', '.ps1', '.ps1xml', '.psm1', '.psd1', '.vbs', '.vbe',
    '.js', '.jse', '.wsf', '.wsh', '.msi', '.msp', '.msc', '.lnk', '.url', '.hta', '.jar', '.reg',
    '.cpl', '.dll', '.sys', '.inf', '.appx', '.msix', '.application', '.gadget'
)

# $true si el nombre se puede abrir con doble clic. Los programas y scripts NO (lo que viene
# del celular no es de confianza). Windows ignora los puntos y espacios finales: se quitan.
function Test-ArchivoAbrible([string]$nombre) {
    if ([string]::IsNullOrWhiteSpace($nombre)) { return $false }
    $ext = [System.IO.Path]::GetExtension($nombre.TrimEnd('.', ' ')).ToLowerInvariant()
    return ($script:ExtBloqueadas -notcontains $ext)
}

# Copia temporal de un archivo del celular: <base>\<hash de id+ruta>\<nombre>. El hash evita que
# dos 'foto.jpg' de carpetas distintas (o de dos celulares) se pisen.
function Get-RutaTempAbrir([string]$base, [string]$id, [string]$rutaCel, [string]$nombre) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($id + '|' + $rutaCel)
    $h = [Convert]::ToHexString([System.Security.Cryptography.SHA1]::HashData($bytes)).Substring(0, 10)
    return (Join-Path (Join-Path $base $h) $nombre)
}

# $true si la excepcion (o una interna) es 'no hay programa asociado' (Win32 1155).
function Test-ErrorSinAsociacion($ex) {
    while ($null -ne $ex) {
        if (($ex -is [System.ComponentModel.Win32Exception]) -and ($ex.NativeErrorCode -eq 1155)) { return $true }
        $ex = $ex.InnerException
    }
    return $false
}

function Get-TextoSinAsociacion([string]$nombre) {
    $ext = [System.IO.Path]::GetExtension($nombre)
    if ([string]::IsNullOrEmpty($ext)) { $ext = 'este archivo' } else { $ext = 'los archivos ' + $ext }
    return ('No hay programa asociado a ' + $ext + '. Elige uno en la ventana "Abrir con" y marca "Siempre"; o clic derecho > Abrir con > Elegir otra aplicacion.')
}

# Abre $ruta con el programa asociado. -Ejecutar y -AbrirCon son inyectables (las pruebas no lanzan nada).
# Sin programa asociado abre ademas la ventana 'Abrir con' de Windows para elegirlo.
function Open-ArchivoPc([string]$ruta, [scriptblock]$Ejecutar = { param($r) Start-Process -FilePath $r -ErrorAction Stop }, [scriptblock]$AbrirCon = { param($r) Start-Process -FilePath 'rundll32.exe' -ArgumentList ('shell32.dll,OpenAs_RunDLL "' + $r + '"') }) {
    $nombre = Split-Path -Leaf $ruta
    if (-not (Test-Path -LiteralPath $ruta -PathType Leaf)) { return @{ Estado = 'error'; Mensaje = 'No existe: ' + $nombre } }
    if (-not (Test-ArchivoAbrible $nombre)) { return @{ Estado = 'bloqueado'; Mensaje = 'Por seguridad no se abre ' + $nombre + ' (programa o script).' } }
    try {
        & $Ejecutar $ruta | Out-Null
        return @{ Estado = 'ok'; Mensaje = 'Abierto: ' + $nombre }
    }
    catch {
        if (-not (Test-ErrorSinAsociacion $_.Exception)) { return @{ Estado = 'error'; Mensaje = 'No pude abrir ' + $nombre + ': ' + $_.Exception.Message } }
        try { & $AbrirCon $ruta } catch { }
        return @{ Estado = 'sinprograma'; Mensaje = (Get-TextoSinAsociacion $nombre) }
    }
}

# Borra la carpeta de copias temporales (los archivos van de solo lectura). Solo borra una carpeta
# que termine en 'scrcpy-lanzador\abrir'; un archivo en uso se queda y se reintenta al iniciar.
function Clear-TempAbrir([string]$base) {
    if ([string]::IsNullOrWhiteSpace($base)) { return }
    if ($base.TrimEnd('\', '/') -notmatch '[\\/]scrcpy-lanzador[\\/]abrir$') { return }
    if (-not (Test-Path -LiteralPath $base -PathType Container)) { return }
    foreach ($f in @(Get-ChildItem -LiteralPath $base -Recurse -File -Force -ErrorAction SilentlyContinue)) {
        try { $f.Attributes = [System.IO.FileAttributes]::Normal } catch { }
    }
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
