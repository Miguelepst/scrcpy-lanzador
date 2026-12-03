# ============================================================
# Modulo 66 - Orquestacion: renombrar en la pestana FTP (F2 / LabelEdit)
# Funciones: Rename-FtpItem, Start-FtpRenombrar, Complete-FtpRenombrar,
# Invoke-FtpRenombrarPendiente. Usa 34 (motor), 49 (Get-FtpDispositivo,
# Update-FtpPc/Cel) y controles de 48. Los handlers (F2, AfterLabelEdit) viven en 70.
# ============================================================
$script:FtpRenPend = $null

# Renombra la entrada $e del panel a $nuevo (el motor valida y nunca pisa). Devuelve $true si renombro.
function Rename-FtpItem([string]$lado, $e, [string]$nuevo) {
    if ($script:Ocupado) { Set-Estado 'Espera a que termine la operacion en curso.' 'warn'; return $false }
    $nuevo = $nuevo.Trim()
    if ($nuevo -eq '' -or $nuevo -ceq $e.Nombre) { return $false }
    if (-not (Test-NombreEntrada $nuevo)) { Set-Estado ('Nombre no valido: ' + $nuevo) 'warn'; return $false }
    try {
        if ($lado -eq 'pc') { [void](Rename-EntradaPc $script:FtpRutaPc $e.Nombre $nuevo) }
        else {
            $d = Get-FtpDispositivo
            if ($null -eq $d) { Set-Estado 'Selecciona un celular listo en la primera pestana.' 'warn'; return $false }
            [void](Rename-EntradaCelular $d.Id $script:FtpRutaCel $e.Nombre $nuevo)
        }
    }
    catch { Set-Estado ('No pude renombrar: ' + $_.Exception.Message) 'err'; return $false }
    if ($lado -eq 'pc') { [void](Update-FtpPc) } else { [void](Update-FtpCel) }
    Set-Estado ('Renombrado: ' + $e.Nombre + ' -> ' + $nuevo) 'ok'
    return $true
}

# F2: empieza la edicion del nombre (LabelEdit) del unico item seleccionado.
function Start-FtpRenombrar([string]$lado) {
    if ($lado -eq 'pc') { $lvx = $lvFtpPc } else { $lvx = $lvFtpCel }
    if ($lvx.SelectedItems.Count -ne 1) { Set-Estado 'Selecciona un solo elemento para renombrar (F2).' 'warn'; return }
    if ($script:Ocupado) { return }
    $lvx.SelectedItems[0].BeginEdit()
}

# AfterLabelEdit: $ev.Label es $null si se cancelo. Siempre CancelEdit: el nombre nuevo lo muestra el refresco
# (si el motor rechaza, queda el viejo). El cambio real se aplaza con BeginInvoke para no tocar la lista dentro del evento.
function Complete-FtpRenombrar([string]$lado, $ev) {
    $ev.CancelEdit = $true
    if ($null -eq $ev.Label) { return }
    if ($lado -eq 'pc') { $lvx = $lvFtpPc } else { $lvx = $lvFtpCel }
    $script:FtpRenPend = @{ Lado = $lado; E = $lvx.Items[$ev.Item].Tag; Nuevo = [string]$ev.Label }
    [void]$form.BeginInvoke([System.Windows.Forms.MethodInvoker]{ Invoke-FtpRenombrarPendiente })
}

function Invoke-FtpRenombrarPendiente {
    $p = $script:FtpRenPend
    $script:FtpRenPend = $null
    if ($null -eq $p) { return }
    [void](Rename-FtpItem $p.Lado $p.E $p.Nuevo)
}
