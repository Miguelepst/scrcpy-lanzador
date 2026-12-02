# pruebas-adb.ps1 - Pruebas de utilidades, adb, conexion WiFi y reporte.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.

# --- Utilidades y motor adb ---
Check 'Get-Rx extrae grupo' { (Get-Rx 'model:Pixel_7 x' 'model:(\S+)') -eq 'Pixel_7' }
Check 'Get-Rx sin match devuelve vacio' { (Get-Rx 'nada' 'model:(\S+)') -eq '' }

$script:AdbMock['devices -l'] = "List of devices attached`nABC123 device product:a model:Pixel_7 device:b transport_id:1`n192.168.1.50:5555 device product:a model:Pixel_7 device:b transport_id:2`nOLD999 unauthorized transport_id:3`n"
$script:AdbMock['-s ABC123 shell getprop ro.serialno'] = "ABC123`n"
$script:AdbMock['-s 192.168.1.50:5555 shell getprop ro.serialno'] = "ABC123`n"

Check 'Get-Dispositivos: cuenta, tipos, estados, modelo, serie' {
    $d = @(Get-Dispositivos)
    ($d.Count -eq 3) -and ($d[0].Tipo -eq 'USB') -and ($d[1].Tipo -eq 'WiFi') -and
    ($d[2].Estado -eq 'unauthorized') -and ($d[0].Modelo -eq 'Pixel 7') -and ($d[0].Serie -eq 'ABC123')
}
Check 'Get-Twin empareja USB con WiFi por serie' {
    $d = @(Get-Dispositivos)
    $t = Get-Twin $d[0] $d
    ($null -ne $t) -and ($t.Id -eq '192.168.1.50:5555')
}

$script:AdbMock['-s ABC123 shell ip route'] = "192.168.1.0/24 dev wlan0 proto kernel scope link src 192.168.1.50`n"
Check 'Get-IpWifi lee la IP de wlan0' { (Get-IpWifi 'ABC123') -eq '192.168.1.50' }

$script:AdbMock['-s ABC123 tcpip 5555'] = 'restarting in TCP mode port: 5555'
$script:AdbMock['connect 192.168.1.50:5555'] = 'connected to 192.168.1.50:5555'
$devFalso = [pscustomobject]@{ Id='ABC123'; Modelo='Pixel 7'; Serie='ABC123'; Tipo='USB'; Estado='device' }

Check 'Conectar-Wifi: exito devuelve Ok y Dest' {
    $r = Conectar-Wifi $devFalso
    $r.Ok -and ($r.Dest -eq '192.168.1.50:5555')
}
Check 'Conectar-Lista: informa progreso por callback (sin GUI)' {
    $script:ProgMsgs = @()
    $r = Conectar-Lista @($devFalso) @() { param($t, $k) $script:ProgMsgs += $t }
    ($r.Nuevos -contains '192.168.1.50:5555') -and ($script:ProgMsgs.Count -eq 1)
}
Check 'Conectar-Lista: si ya hay twin WiFi no reconecta' {
    $twin = [pscustomobject]@{ Id='192.168.1.50:5555'; Modelo='Pixel 7'; Serie='ABC123'; Tipo='WiFi'; Estado='device' }
    $r = Conectar-Lista @($devFalso) @($twin)
    ($r.Nuevos -contains '192.168.1.50:5555') -and ($r.Msgs[0] -match 'ya estaba conectado')
}

# --- Reporte ---
$script:AdbMock['-s ABC123 shell getprop ro.product.model'] = 'Pixel 7'
$script:AdbMock['-s ABC123 shell getprop ro.build.version.release'] = '14'
$script:AdbMock['-s ABC123 shell dumpsys wifi'] = "mWifiInfo SSID: ""Casa"", Frequency: 5180, Link speed: 433, RSSI: -52`n"
Check 'Get-Reporte: banda 5 GHz, velocidad, senal, Android' {
    $script:AdbMock['-s ABC123 shell ip route'] = ''   # sin IP -> sin ping: rapido y determinista
    $rep = Get-Reporte 'ABC123'
    ($rep -match '5 GHz \(5180 MHz\)') -and ($rep -match '433 Mbps') -and ($rep -match '-52 dBm') -and ($rep -match 'Android 14')
}
