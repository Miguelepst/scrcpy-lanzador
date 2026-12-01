# ============================================================
# Modulo 25 - Motor: reporte de conexion por dispositivo
# Funciones: Get-Reporte. Texto plano multilinea; no toca la GUI.
# Depende de: 10-utilidades, 20-adb (Get-IpWifi).
# ============================================================
function Get-Reporte([string]$id) {
    $modelo = (Run-Adb @('-s', $id, 'shell', 'getprop', 'ro.product.model')).Trim()
    $andr   = (Run-Adb @('-s', $id, 'shell', 'getprop', 'ro.build.version.release')).Trim()

    if ($id -match '^(\d+\.\d+\.\d+\.\d+):\d+$') { $ip = $Matches[1] } else { $ip = Get-IpWifi $id }

    $w = Run-Adb @('-s', $id, 'shell', 'dumpsys', 'wifi')
    $infoLines = ($w -split "`n") | Where-Object { $_ -match 'mWifiInfo' }
    $info = $infoLines -join "`n"
    $freq = Get-Rx $info 'Frequency:\s*(\d+)'
    if ($freq -eq '') { $info = $w; $freq = Get-Rx $info 'Frequency:\s*(\d+)' }
    $vel = Get-Rx $info 'Link speed:\s*(\d+)'
    $rssi = Get-Rx $info 'RSSI:\s*(-?\d+)'

    if ($freq -eq '') { $banda = 'No disponible' }
    elseif ([int]$freq -ge 5925) { $banda = '6 GHz (' + $freq + ' MHz)' }
    elseif ([int]$freq -ge 4900) { $banda = '5 GHz (' + $freq + ' MHz)' }
    else { $banda = '2.4 GHz (' + $freq + ' MHz)  <- puede tener lag' }

    if ($vel -eq '') { $vel = 'No disponible' } else { $vel = $vel + ' Mbps' }
    if ($rssi -eq '') { $rssi = 'No disponible' } else { $rssi = $rssi + ' dBm' }

    $lat = 'No disponible'
    if ($ip -ne '') {
        $tiempos = @()
        $png = New-Object System.Net.NetworkInformation.Ping
        for ($n = 1; $n -le 4; $n++) {
            try {
                $r = $png.Send($ip, 1000)
                if ($r.Status -eq 'Success') { $tiempos += $r.RoundtripTime }
            } catch { }
        }
        if ($tiempos.Count -gt 0) {
            $prom = [math]::Round((($tiempos | Measure-Object -Average).Average), 1)
            $lat = [string]$prom + ' ms'
        }
    }
    if ($ip -eq '') { $ip = 'No disponible' }

    $rep = ('== ' + $modelo + ' (Android ' + $andr + ') ==' + "`r`n" + `
            'ID:                ' + $id + "`r`n" + `
            'IP WiFi:           ' + $ip + "`r`n" + `
            'Banda WiFi:        ' + $banda + "`r`n" + `
            'Velocidad enlace:  ' + $vel + "`r`n" + `
            'Senal (RSSI):      ' + $rssi + "`r`n" + `
            'Ping PC > celular: ' + $lat + "`r`n")
    Write-Log ('Reporte ' + $id + ': banda=' + $banda + ' vel=' + $vel + ' rssi=' + $rssi + ' ping=' + $lat)
    return $rep
}
