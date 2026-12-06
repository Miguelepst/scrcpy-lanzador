# ============================================================
# Modulo 49 - Orquestacion: pestana FTP (listar, navegar, crear carpeta y borrar; la copia vive en 68)
# Funciones: Format-Tam, Get-PadrePc, Get-FtpDispositivo, Fill-FtpLista (lista ya ordenada, con lado),
# Update-FtpPc, Update-FtpCel, Enter-FtpTab, Open-FtpItem (carpeta: entra; archivo: lo abre via 72), Go-FtpUp,
# Go-FtpRuta, Go-FtpHome, Get-FtpSeleccionados, Get-FtpMensajeBorrar, Remove-FtpSeleccion,
# New-FtpCarpeta, Go-FtpHome. Usa 32/34 (motor), 55 (Get-Seleccion) y controles de 48. Renombrar vive en 66.
# ============================================================
$script:FtpRutaPc = [Environment]::GetFolderPath('UserProfile')
$script:FtpRutaCel = '/sdcard'

function Format-Tam([int64]$b) {
    if ($b -lt 1024) { return ([string]$b + ' B') }
    $u = @('KB', 'MB', 'GB', 'TB')
    $v = [double]$b
    $i = -1
    while ($v -ge 1024 -and $i -lt 3) { $v = $v / 1024; $i++ }
    return ($v.ToString('0.#', [System.Globalization.CultureInfo]::InvariantCulture) + ' ' + $u[$i])
}

# Carpeta padre en el PC; $null en la raiz (C:\) o si no hay padre.
function Get-PadrePc([string]$ruta) {
    $r = $ruta.TrimEnd('\', '/')
    if ($r -eq '' -or $r -match '^[A-Za-z]:$') { return $null }
    $p = Split-Path -Parent $r
    if ([string]::IsNullOrEmpty($p)) { return $null }
    if ($p -match '^[A-Za-z]:$') { $p = $p + '\' }
    return $p
}

function Get-FtpDispositivo {
    $d = @(Get-Seleccion) | Where-Object { $_.Estado -eq 'device' } | Select-Object -First 1
    if ($d) { return $d }
    return $null
}

# Llena una lista con entradas ya ordenadas y filtradas; $lado = 'pc' | 'cel' (para el tamano de carpetas).
function Fill-FtpLista($lvCtl, $entradas, [string]$lado) {
    $lvCtl.BeginUpdate()
    try {
        $lvCtl.Items.Clear()
        foreach ($e in @($entradas)) {
            $tam = ''
            if ($e.Tipo -eq 'file') { $tam = Format-Tam $e.Tam }
            elseif ($e.Tipo -eq 'dir') { $tam = '<carpeta>' }
            else { $tam = '<enlace>' }
            $it = New-Object System.Windows.Forms.ListViewItem([string]$e.Nombre)
            [void]$it.SubItems.Add($tam)
            [void]$it.SubItems.Add([string]$e.Fecha)
            [void]$it.SubItems.Add((Get-FtpTipoTexto $e))
            [void]$it.SubItems.Add((Format-FtpSize $lado $e))
            $it.Tag = $e
            if ($e.Tipo -ne 'file') { $it.Font = New-Object System.Drawing.Font($lvCtl.Font, [System.Drawing.FontStyle]::Bold) }
            [void]$lvCtl.Items.Add($it)
        }
    }
    finally { $lvCtl.EndUpdate() }
}

function Update-FtpPc {
    Limpiar-FtpTamanos
    try {
        $e = @(Get-EntradasPc $script:FtpRutaPc)
        $script:FtpEntradas.pc = $e
        Invoke-FtpRefrescar 'pc'
        $txtFtpPc.Text = $script:FtpRutaPc
        Set-Estado ('PC: ' + $script:FtpRutaPc + ' (' + $e.Count + ' elementos)') 'ok'
        return $true
    }
    catch {
        $txtFtpPc.Text = $script:FtpRutaPc
        Set-Estado ('PC: ' + $_.Exception.Message) 'err'
        return $false
    }
}

function Update-FtpCel {
    Limpiar-FtpTamanos
    $d = Get-FtpDispositivo
    if ($null -eq $d) {
        $lvFtpCel.Items.Clear()
        $lblFtpInfo.Text = 'Selecciona un celular listo en la primera pestana.'
        return $false
    }
    $lblFtpInfo.Text = 'Celular: ' + $d.Modelo + ' (' + $d.Id + ')'
    $script:FtpDevId = $d.Id
    if ($script:Ocupado) { return $false }
    try {
        $e = @(Get-EntradasCelular $d.Id $script:FtpRutaCel)
        $script:FtpEntradas.cel = $e
        Invoke-FtpRefrescar 'cel'
        $txtFtpCel.Text = $script:FtpRutaCel
        Set-Estado ('Celular: ' + $script:FtpRutaCel + ' (' + $e.Count + ' elementos)') 'ok'
        return $true
    }
    catch {
        $txtFtpCel.Text = $script:FtpRutaCel
        Set-Estado ('Celular: ' + $_.Exception.Message) 'err'
        return $false
    }
}

function Enter-FtpTab {
    [void](Update-FtpPc)
    [void](Update-FtpCel)
}

# $lado = 'pc' | 'cel'; entra a la carpeta seleccionada (doble clic o Enter).
function Open-FtpItem([string]$lado) {
    if ($lado -eq 'pc') { $lvx = $lvFtpPc } else { $lvx = $lvFtpCel }
    if ($lvx.SelectedItems.Count -ne 1) { return }
    $e = $lvx.SelectedItems[0].Tag
    if ($e.Tipo -eq 'file') { Open-FtpArchivo $lado $e; return }
    if ($e.Tipo -ne 'dir') { return }
    if ($lado -eq 'pc') { Go-FtpRuta 'pc' (Join-Path $script:FtpRutaPc $e.Nombre) }
    else { Go-FtpRuta 'cel' (Join-RutaCelular $script:FtpRutaCel $e.Nombre) }
}

function Go-FtpUp([string]$lado) {
    if ($lado -eq 'pc') {
        $p = Get-PadrePc $script:FtpRutaPc
        if ($null -eq $p) { return }
        Go-FtpRuta 'pc' $p
    }
    else { Go-FtpRuta 'cel' (Get-PadreCelular $script:FtpRutaCel) }
}

# Cambia de ruta solo si el listado nuevo funciona; si falla, vuelve a la anterior.
function Go-FtpRuta([string]$lado, [string]$ruta) {
    if ($lado -eq 'pc') {
        $ant = $script:FtpRutaPc
        $script:FtpRutaPc = $ruta
        if (-not (Update-FtpPc)) { $script:FtpRutaPc = $ant; $txtFtpPc.Text = $ant }
        return
    }
    if (-not (Test-RutaCelular $ruta)) { Set-Estado ('Ruta del celular no valida: ' + $ruta) 'err'; $txtFtpCel.Text = $script:FtpRutaCel; return }
    $ant = $script:FtpRutaCel
    $script:FtpRutaCel = $ruta
    if (-not (Update-FtpCel)) { $script:FtpRutaCel = $ant; $txtFtpCel.Text = $ant }
}

# Inicio de cada panel: PC = perfil del usuario, celular = /sdcard.
function Go-FtpHome([string]$lado) {
    if ($lado -eq 'pc') { Go-FtpRuta 'pc' ([Environment]::GetFolderPath('UserProfile')) }
    else { Go-FtpRuta 'cel' '/sdcard' }
}

# Entradas {Nombre,Tipo,Tam,Fecha} seleccionadas en el panel ('pc' | 'cel').
function Get-FtpSeleccionados([string]$lado) {
    if ($lado -eq 'pc') { $lvx = $lvFtpPc } else { $lvx = $lvFtpCel }
    $r = @()
    foreach ($it in $lvx.SelectedItems) { $r += $it.Tag }
    return $r
}

# Texto de la confirmacion de borrado (puro). $modo: 'Papelera' | 'Permanente' (PC) | 'Celular'.
function Get-FtpMensajeBorrar([object[]]$items, [string]$modo) {
    $n = @($items).Count
    $nombres = @($items | Select-Object -First 5 | ForEach-Object { '- ' + $_.Nombre })
    if ($n -gt 5) { $nombres += ('... y ' + ($n - 5) + ' mas') }
    if ($n -eq 1) { $que = '1 elemento' } else { $que = [string]$n + ' elementos' }
    if ($modo -eq 'Papelera') { $cab = 'Enviar a la Papelera ' + $que + '?' }
    elseif ($modo -eq 'Permanente') { $cab = 'Borrar ' + $que + ' del PC? Esta unidad no tiene Papelera: NO se puede deshacer.' }
    else { $cab = 'Borrar ' + $que + ' del celular? NO se puede deshacer.' }
    return ($cab + "`r`n`r`n" + ($nombres -join "`r`n"))
}

# Borra lo seleccionado (la confirmacion la pide 70). PC = Papelera; celular = rm -rf.
function Remove-FtpSeleccion([string]$lado) {
    $items = @(Get-FtpSeleccionados $lado)
    if ($items.Count -eq 0) { return }
    $d = $null
    if ($lado -eq 'cel') {
        $d = Get-FtpDispositivo
        if ($null -eq $d) { Set-Estado 'Selecciona un celular listo en la primera pestana.' 'warn'; return }
    }
    $ok = 0
    $err = @()
    foreach ($e in $items) {
        try {
            if ($lado -eq 'pc') { Remove-EntradaPc (Join-Path $script:FtpRutaPc $e.Nombre) }
            else { Remove-EntradaCelular $d.Id (Join-RutaCelular $script:FtpRutaCel $e.Nombre) }
            $ok++
        }
        catch { $err += ($e.Nombre + ': ' + $_.Exception.Message) }
    }
    if ($lado -eq 'pc') { [void](Update-FtpPc) } else { [void](Update-FtpCel) }
    foreach ($m in $err) { Write-Log ('Borrar fallo: ' + $m) }
    if ($err.Count -gt 0) { Set-Estado ('Borrados ' + $ok + ', con error ' + $err.Count + ': ' + $err[0]) 'err' }
    else { Set-Estado ('Borrados ' + $ok + ' elemento(s)') 'ok' }
}

# Crea una carpeta en la ruta actual del panel y refresca. Devuelve $true si la creo.
function New-FtpCarpeta([string]$lado, [string]$nombre) {
    $nombre = $nombre.Trim()
    if (-not (Test-NombreEntrada $nombre)) { Set-Estado ('Nombre no valido: ' + $nombre) 'warn'; return $false }
    try {
        if ($lado -eq 'pc') { [void](New-CarpetaPc $script:FtpRutaPc $nombre) }
        else {
            $d = Get-FtpDispositivo
            if ($null -eq $d) { Set-Estado 'Selecciona un celular listo en la primera pestana.' 'warn'; return $false }
            [void](New-CarpetaCelular $d.Id $script:FtpRutaCel $nombre)
        }
    }
    catch { Set-Estado ('No pude crear la carpeta: ' + $_.Exception.Message) 'err'; return $false }
    if ($lado -eq 'pc') { [void](Update-FtpPc) } else { [void](Update-FtpCel) }
    Set-Estado ('Carpeta creada: ' + $nombre) 'ok'
    return $true
}
