# ============================================================
# Modulo 55 - Orquestacion: seleccion, comando y botones
# Funciones: Get-Seleccion, Update-Cmd, Update-Botones, Disable-Acciones,
# Ayuda-Src. Une la lista ($lv) con $script:Devs y la caja de comando.
# ============================================================
function Get-Seleccion {
    $r = @()
    foreach ($it in $lv.SelectedItems) {
        foreach ($d in $script:Devs) {
            if ($d.Id -eq [string]$it.Tag) { $r += $d }
        }
    }
    return $r
}

function Update-Cmd {
    $sel = @(Get-Seleccion) | Where-Object { $_.Estado -eq 'device' }
    $first = $sel | Select-Object -First 1
    if ($first) { $d = $first.Id } else { $d = 'ID' }
    $nuevo = 'scrcpy -s ' + $d + (Get-ScrcpyArgs)
    if ($txtCmd.Text -ne $nuevo) { $txtCmd.Text = $nuevo }
}

function Update-Botones {
    $sel = @(Get-Seleccion)
    $listos = @($sel | Where-Object { $_.Estado -eq 'device' })
    $usb    = @($sel | Where-Object { $_.Tipo -eq 'USB' -and $_.Estado -eq 'device' })
    $wifi   = @($sel | Where-Object { $_.Tipo -eq 'WiFi' })
    $btnLanzar.Enabled = ($listos.Count -gt 0)
    $btnRep.Enabled    = ($listos.Count -gt 0)
    $btnWifi.Enabled   = ($usb.Count -gt 0)
    $btnDesc.Enabled   = ($wifi.Count -gt 0)
    $btnRef.Enabled    = $true
}

function Disable-Acciones {
    $btnLanzar.Enabled = $false
    $btnRep.Enabled = $false
    $btnWifi.Enabled = $false
    $btnDesc.Enabled = $false
    $btnRef.Enabled = $false
}

function Ayuda-Src {
    $k = [string]$cbSrc.SelectedItem
    if ($ayudaSrc.ContainsKey($k)) { $lblAyuda.Text = 'Fuente de audio [' + $k + ']: ' + $ayudaSrc[$k] }
}
