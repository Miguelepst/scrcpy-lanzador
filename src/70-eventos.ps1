# ============================================================
# Modulo 70 - Eventos: cableado de controles + timer
# Solo asigna handlers. La logica vive en 49/50/53/55/60/65/68/71.
# Crea $timer (2000 ms -> Check-Procs) y el handler Shown.
# ============================================================
foreach ($o in $opts) { $chk[$o.Id].Add_CheckedChanged({ Update-Cmd }) }
$chk['audiodup'].Add_CheckedChanged({ Audio-Tocado })
$chk['acodec'].Add_CheckedChanged({ Audio-Tocado })
$cbBit.Add_SelectedIndexChanged({ Update-Cmd })
$cbSize.Add_SelectedIndexChanged({ Update-Cmd })
$cbFps.Add_SelectedIndexChanged({ Update-Cmd })
$cbLog.Add_SelectedIndexChanged({ Update-Cmd })
$cbSrc.Add_SelectedIndexChanged({ Audio-Tocado; Ayuda-Src; Update-Cmd })
$cbSrc.Add_MouseEnter({ Ayuda-Src })
$cbBuf.Add_SelectedIndexChanged({ Audio-Tocado; Update-Cmd })
$cbVid.Add_SelectedIndexChanged({ Update-Cmd })
$cbCamId.Add_SelectedIndexChanged({ Update-Cmd })
$cbCamSize.Add_SelectedIndexChanged({ Update-Cmd })
$cbCamFps.Add_SelectedIndexChanged({ Update-Cmd })
# Tema: aplica al instante y guarda; durante Load-Ajustes solo lo aplica 90.
$cbTema.Add_SelectedIndexChanged({ if (-not $script:Cargando) { Apply-Tema ([string]$cbTema.SelectedItem); Save-Ajustes } })
$txtExtra.Add_TextChanged({ Update-Cmd })
$lv.Add_SelectedIndexChanged({ if (-not $script:Llenando) { Update-Botones; Update-Cmd } })

$btnRef.Add_Click({ Refresh-Lista ([bool]$chkAuto.Checked) })

$btnWifi.Add_Click({
    if ($script:Ocupado) { return }
    $sel = @(Get-Seleccion) | Where-Object { $_.Tipo -eq 'USB' -and $_.Estado -eq 'device' }
    if (@($sel).Count -eq 0) { return }
    Disable-Acciones
    $r = Conectar-Lista @($sel) $script:Devs { param($t, $k) Set-Estado $t $k }
    $script:PendNuevos = @($r.Nuevos)
    $script:PendMsgs = @($r.Msgs)
    Refresh-Lista $false
})

$btnDesc.Add_Click({
    if ($script:Ocupado) { return }
    $sel = @(Get-Seleccion) | Where-Object { $_.Tipo -eq 'WiFi' }
    if (@($sel).Count -eq 0) { return }
    Disable-Acciones
    $m = @()
    foreach ($d in $sel) {
        Set-Estado ('Desconectando ' + $d.Id + '...') 'warn'
        $o2 = (Run-Adb @('disconnect', $d.Id)).Trim()
        $m += ($d.Modelo + ': ' + $o2)
    }
    $script:PendMsgs = $m
    Refresh-Lista $false
})

$btnRep.Add_Click({
    if ($script:Ocupado) { return }
    $sel = @(Get-Seleccion) | Where-Object { $_.Estado -eq 'device' }
    if (@($sel).Count -eq 0) { return }
    $script:Ocupado = $true
    Disable-Acciones
    try {
        $txt = ''
        Set-Estado 'Recopilando datos...' 'warn'
        foreach ($d in $sel) { $txt += (Get-Reporte $d.Id) + "`r`n" }
        Set-Reporte $txt
        $tabs.SelectedIndex = 0
        Set-Estado 'Reporte listo' 'ok'
    }
    finally {
        $script:Ocupado = $false
        Update-Botones
    }
})

$btnLanzar.Add_Click({
    if ($script:Ocupado) { return }
    $sel = @(Get-Seleccion) | Where-Object { $_.Estado -eq 'device' }
    if (@($sel).Count -eq 0) { return }
    Start-ScrcpySel $sel
})

$btnCopiar.Add_Click({
    try {
        [System.Windows.Forms.Clipboard]::SetText($txtCmd.Text)
        Set-Estado 'Comando copiado al portapapeles' 'ok'
    } catch { }
})

$btnLogs.Add_Click({
    try {
        if (-not (Test-Path $LogDir)) { [void](New-Item -ItemType Directory -Path $LogDir) }
        Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $LogDir + '"')
    } catch { }
})

$lbPerfiles.Add_SelectedIndexChanged({ Select-PerfilUI })
$btnPerfilNuevo.Add_Click({ New-PerfilUI })
$btnPerfilGuardar.Add_Click({ Save-PerfilUI })
$btnPerfilEliminar.Add_Click({
    $p = Get-PerfilUISeleccionado
    if ($null -eq $p) { Set-Estado 'Selecciona un perfil para eliminar.' 'warn'; return }
    $r = [System.Windows.Forms.MessageBox]::Show('Eliminar el perfil ' + $p.Nombre + '?', 'Perfiles', 'YesNo', 'Question')
    if ($r -eq [System.Windows.Forms.DialogResult]::Yes) { Remove-PerfilUI -Confirmed }
})
$btnPerfilUsar.Add_Click({ Use-PerfilUI })

# --- Pestana FTP: confirmaciones y dialogos (la logica vive en 49/34) ---
function Confirm-FtpBorrar([string]$lado) {
    $items = @(Get-FtpSeleccionados $lado)
    if ($items.Count -eq 0) { return }
    if ($lado -eq 'pc') { $modo = Get-ModoBorradoPc $script:FtpRutaPc } else { $modo = 'Celular' }
    $r = [System.Windows.Forms.MessageBox]::Show((Get-FtpMensajeBorrar $items $modo), 'Borrar', 'YesNo', 'Warning', 'Button2')
    if ($r -eq [System.Windows.Forms.DialogResult]::Yes) { Remove-FtpSeleccion $lado }
}

function Request-FtpNuevaCarpeta([string]$lado) {
    $n = [Microsoft.VisualBasic.Interaction]::InputBox('Nombre de la carpeta nueva:', 'Nueva carpeta', 'Nueva carpeta')
    if ($n.Trim() -eq '') { return }
    [void](New-FtpCarpeta $lado $n)
}

# --- Pestana FTP (48/49): solo delega ---
$tabs.Add_SelectedIndexChanged({ if ($tabs.SelectedTab -eq $tp5) { Enter-FtpTab } })
$btnFtpRef.Add_Click({ Enter-FtpTab })
$btnFtpPcUp.Add_Click({ Go-FtpUp 'pc' })
$btnFtpCelUp.Add_Click({ Go-FtpUp 'cel' })
$btnFtpPcHome.Add_Click({ Go-FtpHome 'pc' })
$btnFtpCelHome.Add_Click({ Go-FtpHome 'cel' })
$btnFtpPcNueva.Add_Click({ Request-FtpNuevaCarpeta 'pc' })
$btnFtpCelNueva.Add_Click({ Request-FtpNuevaCarpeta 'cel' })
$lvFtpPc.Add_DoubleClick({ Open-FtpItem 'pc' })
$lvFtpCel.Add_DoubleClick({ Open-FtpItem 'cel' })
# Shift + rueda = scroll horizontal de la tabla (la logica vive en 37).
$lvFtpPc.Add_MouseWheel({ Invoke-RuedaHorizontal $lvFtpPc $_ })
$lvFtpCel.Add_MouseWheel({ Invoke-RuedaHorizontal $lvFtpCel $_ })
$lvFtpPc.Add_KeyDown({ if ($_.KeyCode -eq 'Return') { Open-FtpItem 'pc' } elseif ($_.KeyCode -eq 'Back') { Go-FtpUp 'pc' } elseif ($_.KeyCode -eq 'Delete') { Confirm-FtpBorrar 'pc' } elseif ($_.KeyCode -eq 'F2') { Start-FtpRenombrar 'pc' } elseif ($_.Control -and $_.KeyCode -eq 'C') { Set-FtpPortapapeles 'pc' } elseif ($_.Control -and $_.KeyCode -eq 'X') { Set-FtpCortar 'pc' } elseif ($_.Control -and $_.KeyCode -eq 'V') { Invoke-FtpPegar 'pc' } })
$lvFtpCel.Add_KeyDown({ if ($_.KeyCode -eq 'Return') { Open-FtpItem 'cel' } elseif ($_.KeyCode -eq 'Back') { Go-FtpUp 'cel' } elseif ($_.KeyCode -eq 'Delete') { Confirm-FtpBorrar 'cel' } elseif ($_.KeyCode -eq 'F2') { Start-FtpRenombrar 'cel' } elseif ($_.Control -and $_.KeyCode -eq 'C') { Set-FtpPortapapeles 'cel' } elseif ($_.Control -and $_.KeyCode -eq 'X') { Set-FtpCortar 'cel' } elseif ($_.Control -and $_.KeyCode -eq 'V') { Invoke-FtpPegar 'cel' } })
$lvFtpPc.Add_AfterLabelEdit({ Complete-FtpRenombrar 'pc' $_ })
$lvFtpCel.Add_AfterLabelEdit({ Complete-FtpRenombrar 'cel' $_ })
$lvFtpPc.Add_ColumnClick({ Invoke-FtpOrdenar 'pc' $_.Column })
$lvFtpCel.Add_ColumnClick({ Invoke-FtpOrdenar 'cel' $_.Column })
$lvFtpPc.Add_MouseMove({ Update-FtpTooltip 'pc' $_ })
$lvFtpCel.Add_MouseMove({ Update-FtpTooltip 'cel' $_ })
$lvFtpPc.Add_MouseLeave({ Hide-FtpTooltip })
$lvFtpCel.Add_MouseLeave({ Hide-FtpTooltip })
$cbFiltroPc.Add_SelectedIndexChanged({ Invoke-FtpRefrescar 'pc' })
$cbFiltroCel.Add_SelectedIndexChanged({ Invoke-FtpRefrescar 'cel' })
$tmrTam.Add_Tick({ Invoke-TamanoTick })
$menuEstado.Items[0].Add_Click({ [System.Windows.Forms.Clipboard]::SetText($lblEstado.Text.Trim()) })
# Arrastrar y soltar (68/69/71): entre paneles copia; en el mismo panel sobre una carpeta mueve (Ctrl copia). El Explorador solo suelta en Celular.
$lvFtpPc.Add_ItemDrag({ Start-FtpArrastre 'pc' })
$lvFtpCel.Add_ItemDrag({ Start-FtpArrastre 'cel' })
$lvFtpPc.Add_DragEnter({ $_.Effect = Get-FtpEfectoDrop 'pc' (Get-FtpOrigenDrop $_.Data) ((([int]$_.KeyState) -band 8) -ne 0) })
$lvFtpPc.Add_DragOver({ $_.Effect = Get-FtpEfectoDrop 'pc' (Get-FtpOrigenDrop $_.Data) ((([int]$_.KeyState) -band 8) -ne 0); Set-FtpDropHover 'pc' $_ })
$lvFtpPc.Add_DragLeave({ Clear-FtpDropHover })
$lvFtpPc.Add_DragDrop({ Receive-FtpDrop 'pc' $_ })
$lvFtpCel.Add_DragEnter({ $_.Effect = Get-FtpEfectoDrop 'cel' (Get-FtpOrigenDrop $_.Data) ((([int]$_.KeyState) -band 8) -ne 0) })
$lvFtpCel.Add_DragOver({ $_.Effect = Get-FtpEfectoDrop 'cel' (Get-FtpOrigenDrop $_.Data) ((([int]$_.KeyState) -band 8) -ne 0); Set-FtpDropHover 'cel' $_ })
$lvFtpCel.Add_DragLeave({ Clear-FtpDropHover })
$lvFtpCel.Add_DragDrop({ Receive-FtpDrop 'cel' $_ })
# Con una copia en curso no se cierra la ventana (adb quedaria huerfano).
$form.Add_FormClosing({ if ($script:FtpCopiando) { $_.Cancel = $true; Set-Estado 'Hay una copia en curso: espera a que termine.' 'warn' } })
$txtFtpPc.Add_KeyDown({ if ($_.KeyCode -eq 'Return') { Go-FtpRuta 'pc' $txtFtpPc.Text.Trim() } })
$txtFtpCel.Add_KeyDown({ if ($_.KeyCode -eq 'Return') { Go-FtpRuta 'cel' $txtFtpCel.Text.Trim() } })

$btnCerrar.Add_Click({ $form.Close() })

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 2000
$timer.Add_Tick({ Check-Procs })

$form.Add_Shown({
    # Pinta todo mientras es invisible y recien entonces la muestra; adb (Refresh-Lista) bloquea el hilo despues.
    try { $form.Refresh() } finally { $form.Opacity = 1; Close-Splash }
    Refresh-Lista ([bool]$chkAuto.Checked)
    $timer.Start()
})
