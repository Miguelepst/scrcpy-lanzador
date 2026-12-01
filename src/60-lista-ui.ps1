# ============================================================
# Modulo 60 - Orquestacion: llenar y refrescar la lista
# Funciones: Fill-Lista, Refresh-Lista. Une motor (20/25) con GUI.
# Pasa el callback de progreso a Conectar-Lista.
# ============================================================
function Fill-Lista($devs, [string[]]$selIds) {
    $parts = @()
    foreach ($d in $devs) { $parts += ($d.Id + '|' + $d.Estado + '|' + $d.Modelo + '|' + $d.Serie + '|' + $d.Tipo) }
    $sig = $parts -join ';'
    $script:Llenando = $true
    try {
        if ($sig -ne $script:LvSig) {
            $lv.BeginUpdate()
            $lv.Items.Clear()
            foreach ($d in $devs) {
                $it = New-Object System.Windows.Forms.ListViewItem($d.Tipo)
                [void]$it.SubItems.Add($d.Id)
                [void]$it.SubItems.Add($d.Modelo)
                [void]$it.SubItems.Add($d.Serie)
                [void]$it.SubItems.Add($d.Estado)
                $it.Tag = $d.Id
                if ($d.Estado -ne 'device') { $it.ForeColor = [System.Drawing.Color]::Firebrick }
                [void]$lv.Items.Add($it)
            }
            $lv.EndUpdate()
            $script:LvSig = $sig
        }
        foreach ($it in $lv.Items) {
            $want = ($selIds -contains [string]$it.Tag)
            if ($it.Selected -ne $want) { $it.Selected = $want }
        }
    }
    finally { $script:Llenando = $false }
}

function Refresh-Lista([bool]$auto) {
    if ($script:Ocupado) { return }
    $script:Ocupado = $true
    $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    try {
        $prevSel = @()
        foreach ($it in $lv.SelectedItems) { $prevSel += [string]$it.Tag }

        $devs = @(Get-Dispositivos)
        $nuevos = @($script:PendNuevos)
        $msgs = @($script:PendMsgs)
        $script:PendNuevos = @()
        $script:PendMsgs = @()

        if ($auto) {
            $usb = @()
            foreach ($d in $devs) {
                if ($d.Tipo -eq 'USB' -and $d.Estado -eq 'device') {
                    if (-not (Get-Twin $d $devs)) { $usb += $d }
                }
            }
            if ($usb.Count -gt 0) {
                Disable-Acciones
                $r = Conectar-Lista $usb $devs { param($t, $k) Set-Estado $t $k }
                $nuevos += @($r.Nuevos)
                $msgs += @($r.Msgs)
                $devs = @(Get-Dispositivos)
            }
        }

        $script:Devs = $devs

        # Que filas quedan seleccionadas
        $ids = @()
        if ($nuevos.Count -gt 0) { $ids = $nuevos }
        else {
            foreach ($p in $prevSel) {
                foreach ($d in $devs) { if ($d.Id -eq $p) { $ids += $p } }
            }
            if ($ids.Count -eq 0 -and $devs.Count -eq 1 -and $devs[0].Estado -eq 'device') { $ids = @($devs[0].Id) }
        }
        Fill-Lista $devs $ids

        $hayUnauth = $false
        foreach ($d in $devs) { if ($d.Estado -eq 'unauthorized') { $hayUnauth = $true } }

        # Reporte: solo se toca si hay novedades (evita parpadeos)
        if ($msgs.Count -gt 0 -or $nuevos.Count -gt 0) {
            $txt = ''
            if ($msgs.Count -gt 0) { $txt = ($msgs -join "`r`n") + "`r`n`r`n" }
            foreach ($id in $nuevos) { $txt += (Get-Reporte $id) + "`r`n" }
            if ($hayUnauth) { $txt += "Hay un celular pidiendo autorizacion: acepta la depuracion USB en su pantalla y pulsa 'Actualizar lista'." + "`r`n" }
            Set-Reporte $txt
            $script:ReporteInicial = $false
        }
        elseif ($script:ReporteInicial -or $devs.Count -eq 0 -or $hayUnauth) {
            if ($hayUnauth) {
                $txt = "Hay un celular pidiendo autorizacion: acepta la depuracion USB en su pantalla y pulsa 'Actualizar lista'."
            } elseif ($devs.Count -eq 0) {
                $txt = 'No hay dispositivos. Conecta un celular por USB (con depuracion USB activa) y pulsa Actualizar lista.'
            } else {
                $txt = 'Selecciona uno o varios celulares y usa Lanzar, Ver reporte, Conectar por WiFi o Desconectar WiFi.'
            }
            Set-Reporte $txt
            $script:ReporteInicial = $false
        }

        # Estado
        $huboFallo = $false
        foreach ($m in $msgs) { if ($m -like '*no pude*') { $huboFallo = $true } }
        if ($nuevos.Count -gt 0 -and -not $huboFallo) { Set-Estado 'CONECTADO POR WIFI - YA PUEDES DESCONECTAR EL CABLE USB' 'ok' }
        elseif ($huboFallo) { Set-Estado 'Alguna conexion fallo (ver reporte y logs)' 'err' }
        elseif ($devs.Count -eq 0) { Set-Estado 'Sin dispositivos' 'warn' }
        else { Set-Estado ([string]$devs.Count + ' dispositivo(s) en la lista') 'ok' }

        Update-Botones
        Update-Cmd
    }
    finally {
        $form.Cursor = [System.Windows.Forms.Cursors]::Default
        $script:Ocupado = $false
    }
}
