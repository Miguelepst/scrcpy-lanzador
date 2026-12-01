# ============================================================
# Modulo 20 - Motor adb: dispositivos y conexion WiFi (ESTABLE)
# Funciones: Get-Dispositivos, Get-Twin, Get-IpWifi, Conectar-Wifi,
# Conectar-Lista. No toca la GUI: el progreso va por callback -Progreso.
# Depende de: 10-utilidades, $Port, $Adb.
# ============================================================
function Get-Dispositivos {
    $out = Run-Adb @('devices', '-l')
    $list = @()
    foreach ($l in ($out -split "`n")) {
        $l = $l.Trim()
        if ($l -match '^(\S+)\s+(device|unauthorized|offline|no permissions)\b(.*)$') {
            $id = $Matches[1]
            $estado = $Matches[2]
            $rest = $Matches[3]
            $modelo = (Get-Rx $rest 'model:(\S+)') -replace '_', ' '
            if (($id -match '^\d+\.\d+\.\d+\.\d+:\d+$') -or ($id -match '_adb-tls')) { $tipo = 'WiFi' } else { $tipo = 'USB' }
            $serie = ''
            if ($estado -eq 'device') {
                $serie = (Run-Adb @('-s', $id, 'shell', 'getprop', 'ro.serialno')).Trim()
                if ($modelo -eq '') { $modelo = (Run-Adb @('-s', $id, 'shell', 'getprop', 'ro.product.model')).Trim() }
            }
            $list += [pscustomobject]@{ Id = $id; Tipo = $tipo; Estado = $estado; Modelo = $modelo; Serie = $serie }
        }
    }
    return $list
}

function Get-Twin($d, $all) {
    if ($d.Serie -eq '') { return $null }
    foreach ($x in $all) {
        if ($x.Tipo -eq 'WiFi' -and $x.Estado -eq 'device' -and $x.Serie -eq $d.Serie) { return $x }
    }
    return $null
}

function Get-IpWifi([string]$id) {
    $rutas = Run-Adb @('-s', $id, 'shell', 'ip', 'route')
    foreach ($l in ($rutas -split "`n")) {
        if ($l -like '*wlan0*') {
            $ip = Get-Rx $l 'src\s+(\d+\.\d+\.\d+\.\d+)'
            if ($ip -ne '') { return $ip }
        }
    }
    return ''
}

function Conectar-Wifi($dev) {
    $nombre = $dev.Modelo + ' (' + $dev.Id + ')'
    $ip = Get-IpWifi $dev.Id
    if ($ip -eq '') {
        return @{ Ok = $false; Dest = ''; Msg = ($nombre + ': no pude obtener la IP WiFi. Esta conectado a una red WiFi?') }
    }
    [void](Run-Adb @('-s', $dev.Id, 'tcpip', $Port))
    Wait-Ms 3000
    $dest = "${ip}:$Port"
    $res = ''
    for ($n = 1; $n -le 3; $n++) {
        $res = Run-Adb @('connect', $dest)
        if (($res -match 'connected to') -and ($res -notmatch 'cannot|failed|unable')) {
            return @{ Ok = $true; Dest = $dest; Msg = ($nombre + ': conectado por WiFi en ' + $dest) }
        }
        Wait-Ms 2000
    }
    return @{ Ok = $false; Dest = $dest; Msg = ($nombre + ': no pude conectar a ' + $dest + '. Respuesta de adb: ' + $res.Trim() + ' (revisa que PC y celular esten en la misma red, no de invitados)') }
}

function Conectar-Lista($usb, $all, [scriptblock]$Progreso = $null) {
    $nuevos = @()
    $msgs = @()
    foreach ($d in $usb) {
        $twin = Get-Twin $d $all
        if ($twin) {
            $msgs += ($d.Modelo + ': ya estaba conectado por WiFi (' + $twin.Id + ')')
            $nuevos += $twin.Id
            continue
        }
        if ($Progreso) { & $Progreso ('Conectando por WiFi: ' + $d.Modelo + '...') 'warn' }
        $r = Conectar-Wifi $d
        $msgs += $r.Msg
        if ($r.Ok) { $nuevos += $r.Dest }
    }
    return @{ Nuevos = $nuevos; Msgs = $msgs }
}
