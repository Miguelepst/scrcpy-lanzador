# ============================================================
# Modulo 49 - Orquestacion: pestana FTP (listar y navegar; no copia)
# Funciones: Format-Tam, Get-PadrePc, Get-FtpDispositivo, Fill-FtpLista,
# Update-FtpPc, Update-FtpCel, Enter-FtpTab, Open-FtpItem, Go-FtpUp,
# Go-FtpRuta. Usa 32 (listado), 55 (Get-Seleccion) y controles de 48.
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

function Fill-FtpLista($lvCtl, $entradas) {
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
            $it.Tag = $e
            if ($e.Tipo -ne 'file') { $it.Font = New-Object System.Drawing.Font($lvCtl.Font, [System.Drawing.FontStyle]::Bold) }
            [void]$lvCtl.Items.Add($it)
        }
    }
    finally { $lvCtl.EndUpdate() }
}

function Update-FtpPc {
    try {
        $e = @(Get-EntradasPc $script:FtpRutaPc)
        Fill-FtpLista $lvFtpPc $e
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
    $d = Get-FtpDispositivo
    if ($null -eq $d) {
        $lvFtpCel.Items.Clear()
        $lblFtpInfo.Text = 'Selecciona un celular listo en la primera pestana.'
        return $false
    }
    $lblFtpInfo.Text = 'Celular: ' + $d.Modelo + ' (' + $d.Id + ')'
    if ($script:Ocupado) { return $false }
    try {
        $e = @(Get-EntradasCelular $d.Id $script:FtpRutaCel)
        Fill-FtpLista $lvFtpCel $e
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
