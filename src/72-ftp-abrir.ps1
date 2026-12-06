# ============================================================
# Modulo 72 - Orquestacion: abrir un archivo de la pestana FTP con doble clic o Enter
# Funciones: Get-TipoAbrir, Test-ArchivoGrande (puras), Confirm-FtpAbrirGrande, Open-FtpArchivo $lado $e.
# PC: abre directo (33b). Celular: adb pull a una carpeta temporal (ejecutor async de 68, progreso de 69) y abre la copia.
# La copia es de solo lectura y no vuelve al celular. Usa 49 (Get-FtpDispositivo), 33 (Get-ComandoTransfer) y 33b.
# ============================================================
$script:AbrirTempBase = Join-Path ([System.IO.Path]::GetTempPath()) 'scrcpy-lanzador\abrir'
$script:AbrirTopeMB = 200

# Estado de 33b -> tipo de aviso de Set-Estado.
function Get-TipoAbrir([string]$estado) {
    switch ($estado) { 'ok' { return 'ok' } 'error' { return 'err' } default { return 'warn' } }
}

function Test-ArchivoGrande([int64]$bytes, [int]$topeMB = $script:AbrirTopeMB) {
    return ($bytes -gt ([int64]$topeMB * 1MB))
}

function Confirm-FtpAbrirGrande($e) {
    $txt = $e.Nombre + ' pesa ' + (Format-Tam ([int64]$e.Tam)) + '. Se descargara al PC para abrirlo. Continuar?'
    $r = [System.Windows.Forms.MessageBox]::Show($txt, 'Abrir archivo del celular', 'YesNo', 'Question', 'Button2')
    return ($r -eq 'Yes')
}

function Show-FtpAbrirResultado($r) {
    Set-Estado $r.Mensaje (Get-TipoAbrir $r.Estado)
}

function Open-FtpArchivo([string]$lado, $e) {
    if (-not (Test-ArchivoAbrible $e.Nombre)) {
        Show-FtpAbrirResultado @{ Estado = 'bloqueado'; Mensaje = 'Por seguridad no se abre ' + $e.Nombre + ' (programa o script).' }
        return
    }
    if ($lado -eq 'pc') { Show-FtpAbrirResultado (Open-ArchivoPc (Join-Path $script:FtpRutaPc $e.Nombre)); return }
    if ($script:FtpCopiando -or $script:Ocupado) { Set-Estado 'Hay otra operacion en curso.' 'warn'; return }
    $d = Get-FtpDispositivo
    if ($null -eq $d) { Set-Estado 'Selecciona un celular listo en la primera pestana.' 'warn'; return }
    if ((Test-ArchivoGrande ([int64]$e.Tam)) -and -not (Confirm-FtpAbrirGrande $e)) { Set-Estado 'Apertura cancelada.' 'warn'; return }
    $orig = Join-RutaCelular $script:FtpRutaCel $e.Nombre
    $dest = Get-RutaTempAbrir $script:AbrirTempBase $d.Id $orig $e.Nombre
    $r = $null
    $script:Ocupado = $true
    $script:FtpCopiando = $true
    $tp5.Enabled = $false
    $script:FtpProgreso = Show-FtpProgreso 1
    try {
        $dir = Split-Path -Parent $dest
        [void](New-Item -ItemType Directory -Path $dir -Force)
        if (Test-Path -LiteralPath $dest) { (Get-Item -LiteralPath $dest -Force).Attributes = [System.IO.FileAttributes]::Normal; Remove-Item -LiteralPath $dest -Force }
        Update-FtpProgreso $script:FtpProgreso ('Transfiriendo 1 de 1: ' + $e.Nombre)
        $txt = Invoke-AdbAsync (Get-ComandoTransfer $d.Id 'Recibir' $orig $dir $e.Nombre $false $false)
        if (-not (Test-Path -LiteralPath $dest -PathType Leaf) -or ($txt -match '(?im)^\s*(adb: )?error:')) {
            $r = @{ Estado = 'error'; Mensaje = 'No pude bajar ' + $e.Nombre + ' del celular.' }
        }
        else { (Get-Item -LiteralPath $dest).IsReadOnly = $true }
    }
    catch {
        Write-Log ('Abrir fallo: ' + $_.Exception.Message)
        $r = @{ Estado = 'error'; Mensaje = 'No pude abrir ' + $e.Nombre + ': ' + $_.Exception.Message }
    }
    finally {
        Close-FtpProgreso $script:FtpProgreso
        $script:FtpProgreso = $null
        $script:Ocupado = $false
        $script:FtpCopiando = $false
        $tp5.Enabled = $true
    }
    if ($null -eq $r) { $r = Open-ArchivoPc $dest }
    Show-FtpAbrirResultado $r
}
