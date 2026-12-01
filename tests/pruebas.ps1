#Requires -Version 7.0
# pruebas.ps1 - Pruebas de regresion SIN GUI (no necesitan Windows ni adb ni scrcpy).
# Ejecutar:  pwsh -NoProfile -File tests/pruebas.ps1   (o doble clic en pruebas.bat)
# Si Windows lo bloquea ("is not digitally signed"): ver README.md, Solucion de problemas.
# Cubren: parseo de adb, conexion WiFi, reporte, argumentos scrcpy, INI,
#         y equivalencia funcion-por-funcion contra el original.
param([string]$Root = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
$script:Total = 0
$script:Fallos = 0

function Check([string]$nombre, [scriptblock]$t) {
    $script:Total++
    try {
        $r = & $t
        if ($r) { Write-Host ("OK    " + $nombre) -ForegroundColor Green }
        else { $script:Fallos++; Write-Host ("FALLO " + $nombre) -ForegroundColor Red }
    } catch {
        $script:Fallos++
        Write-Host ("FALLO " + $nombre + " -> " + $_.Exception.Message) -ForegroundColor Red
    }
}

# --- Entorno simulado: rutas temporales y estado minimo ---
$script:Port = '5555'
$tmp = [System.IO.Path]::GetTempPath()
$script:ToolLog = Join-Path $tmp ('scrcpy_test_' + [guid]::NewGuid().ToString('N') + '.log')
$script:IniFile = Join-Path $tmp ('scrcpy_test_' + [guid]::NewGuid().ToString('N') + '.ini')
$script:Cargando = $false
$script:AdbMock = @{}

. (Join-Path $Root 'src/10-utilidades.ps1')
. (Join-Path $Root 'src/20-adb.ps1')
. (Join-Path $Root 'src/25-reporte.ps1')
. (Join-Path $Root 'src/30-datos-opciones.ps1')
. (Join-Path $Root 'src/50-ajustes.ps1')

# Mocks: adb falso (respuestas por comando) y espera sin GUI
function Run-Adb([string[]]$a) {
    $k = $a -join ' '
    if ($script:AdbMock.ContainsKey($k)) { return $script:AdbMock[$k] }
    return ''
}
function Wait-Ms([int]$ms) { }

# Controles falsos: mismas propiedades que usan las funciones reales
function New-FakeChk([bool]$v) { return [pscustomobject]@{ Checked = $v } }
function New-FakeCombo([string[]]$items, [int]$idx) {
    $o = [pscustomobject]@{ Items = $items; SelectedIndex = $idx }
    $o | Add-Member -MemberType ScriptProperty -Name SelectedItem -Value {
        if ($this.SelectedIndex -ge 0) { $this.Items[$this.SelectedIndex] } else { $null }
    }
    return $o
}
function Reset-Fakes {
    $script:chk = @{}
    foreach ($o in $script:opts) { $script:chk[$o.Id] = New-FakeChk ([bool]$o.Def) }
    $script:cbBit  = New-FakeCombo @('Por defecto','2M','4M','6M','8M','12M','16M') 3
    $script:cbSize = New-FakeCombo @('Sin limite','800','1024','1280','1600','1920') 3
    $script:cbFps  = New-FakeCombo @('Sin limite','30','60') 0
    $script:cbSrc  = New-FakeCombo @('Por defecto','output','playback','mic','mic-unprocessed','voice-performance') 0
    $script:cbBuf  = New-FakeCombo @('Por defecto','10','20','30','40','50','80','100','150','200') 0
    $script:cbLog  = New-FakeCombo @('Por defecto','verbose','debug','info','warn','error') 0
    $script:cbVid = New-FakeCombo @('Pantalla (por defecto)','Camara') 0
    $script:cbCamId = New-FakeCombo @('Por defecto','0','1') 0
    $script:cbCamSize = New-FakeCombo @('Por defecto','640x480','1280x720','1920x1080') 0
    $script:cbCamFps = New-FakeCombo @('Por defecto','30','60') 0
    $script:txtExtra = [pscustomobject]@{ Text = '' }
    $script:chkAuto = New-FakeChk $true
    $script:chkLog  = New-FakeChk $true
}
Reset-Fakes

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

# --- Argumentos scrcpy (los mismos valores por defecto que la GUI real) ---
Check 'Args por defecto: --no-audio + bitrate 6M + size 1280' {
    Reset-Fakes
    (Get-ScrcpyArgs) -eq ' --no-audio --video-bit-rate 6M --max-size 1280'
}
Check 'Args: --no-control ignora opciones que requieren control' {
    Reset-Fakes
    $script:chk['nocontrol'].Checked = $true
    $script:chk['k'].Checked = $true
    $script:chk['screenoff'].Checked = $true
    $script:chk['ontop'].Checked = $true
    (Get-ScrcpyArgs) -eq ' --always-on-top --no-control --no-audio --video-bit-rate 6M --max-size 1280'
}
Check 'Args: --audio-dup fuerza fuente playback' {
    Reset-Fakes
    $script:chk['noaudio'].Checked = $false
    $script:chk['audiodup'].Checked = $true
    (Get-ScrcpyArgs) -eq ' --audio-source=playback --audio-dup --video-bit-rate 6M --max-size 1280'
}
Check 'Args: fuente, buffer, fps, verbosity y extra' {
    Reset-Fakes
    $script:chk['noaudio'].Checked = $false
    $script:cbSrc.SelectedIndex = 3   # mic
    $script:cbBuf.SelectedIndex = 4   # 40
    $script:cbFps.SelectedIndex = 1   # 30
    $script:cbLog.SelectedIndex = 2   # debug
    $script:txtExtra.Text = '--crop=1080:1920:0:0'
    (Get-ScrcpyArgs) -eq ' --audio-source=mic --audio-buffer=40 --video-bit-rate 6M --max-size 1280 --max-fps 30 --verbosity=debug --crop=1080:1920:0:0'
}
Check 'Audio-Tocado: dup elige playback y desmarca no-audio' {
    Reset-Fakes
    $script:chk['audiodup'].Checked = $true
    Audio-Tocado
    ($script:cbSrc.SelectedItem -eq 'playback') -and (-not $script:chk['noaudio'].Checked)
}

# --- Persistencia INI ---
Check 'Ajustes: guardar y cargar (roundtrip completo)' {
    Reset-Fakes
    $script:chk['ontop'].Checked = $true
    $script:chk['noaudio'].Checked = $false
    $script:cbBit.SelectedIndex = 5    # 12M
    $script:cbSrc.SelectedIndex = 2    # playback
    $script:txtExtra.Text = '--record=x.mp4'
    $script:chkAuto.Checked = $false
    Save-Ajustes
    Reset-Fakes
    Load-Ajustes
    ($script:chk['ontop'].Checked) -and (-not $script:chk['noaudio'].Checked) -and
    ($script:cbBit.SelectedItem -eq '12M') -and ($script:cbSrc.SelectedItem -eq 'playback') -and
    ($script:txtExtra.Text -eq '--record=x.mp4') -and (-not $script:chkAuto.Checked)
}

# --- Camara: regresiones y compatibilidad de parametros ---
Check 'Camara: pantalla conserva el comando anterior' {
    Reset-Fakes
    (Get-ScrcpyArgs) -eq ' --no-audio --video-bit-rate 6M --max-size 1280'
}
Check 'Camara: ejemplo frontal 720p 30 fps sin control' {
    Reset-Fakes
    $script:chk['nocontrol'].Checked = $true
    $script:cbVid.SelectedIndex = 1
    $script:cbCamId.SelectedIndex = 2
    $script:cbCamSize.SelectedIndex = 2
    $script:cbCamFps.SelectedIndex = 1
    (Get-ScrcpyArgs) -eq ' --no-control --no-audio --video-source=camera --camera-id=1 --camera-size=1280x720 --camera-fps=30 --video-bit-rate 6M'
}
Check 'Camara: camera-size excluye max-size aunque este seleccionado' {
    Reset-Fakes
    $script:cbVid.SelectedIndex = 1
    $script:cbCamSize.SelectedIndex = 3
    $a = Get-ScrcpyArgs
    ($a -match '--camera-size=1920x1080') -and ($a -notmatch '--max-size')
}
Check 'Camara: sin camera-size se conserva max-size' {
    Reset-Fakes
    $script:cbVid.SelectedIndex = 1
    $a = Get-ScrcpyArgs
    ($a -match '--video-source=camera') -and ($a -match '--max-size 1280') -and ($a -notmatch '--camera-size')
}
Check 'Camara: los parametros no se emiten en modo pantalla' {
    Reset-Fakes
    $script:cbCamId.SelectedIndex = 2
    $script:cbCamFps.SelectedIndex = 2
    $a = Get-ScrcpyArgs
    ($a -notmatch '--camera-') -and ($a -notmatch '--video-source')
}
Check 'Camara: roundtrip INI de los cuatro controles' {
    Reset-Fakes
    $script:cbVid.SelectedIndex = 1
    $script:cbCamId.SelectedIndex = 2
    $script:cbCamSize.SelectedIndex = 2
    $script:cbCamFps.SelectedIndex = 1
    Save-Ajustes
    Reset-Fakes
    Load-Ajustes
    ($script:cbVid.SelectedIndex -eq 1) -and ($script:cbCamId.SelectedIndex -eq 2) -and
    ($script:cbCamSize.SelectedIndex -eq 2) -and ($script:cbCamFps.SelectedIndex -eq 1)
}
Check 'INI antiguo: sin claves de camara conserva pantalla por defecto' {
    Set-Content -Path $script:IniFile -Value @('bitrate=4M','size=1280','extra=') -Encoding UTF8
    Reset-Fakes
    Load-Ajustes
    ($script:cbVid.SelectedIndex -eq 0) -and ((Get-ScrcpyArgs) -notmatch '--video-source')
}

# --- Perfiles: almacenamiento, validacion y controlador sin WinForms ---
$script:ScriptDir = Join-Path $tmp ('scrcpy_profiles_' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $script:ScriptDir)
. (Join-Path $Root 'src/31-perfiles.ps1')
$script:Estados = @()
function Set-Estado([string]$txt, [string]$tipo) { $script:Estados += ,@($txt,$tipo) }
function Update-Cmd { $script:VistaPrevia = $txtExtra.Text }
. (Join-Path $Root 'src/67-perfiles-ui.ps1')
$script:lbPerfiles = [pscustomobject]@{ Items=[System.Collections.ArrayList]::new(); SelectedIndex=-1 }
$script:txtPerfilNombre = [pscustomobject]@{ Text='' }
$script:txtPerfilNombre | Add-Member -MemberType ScriptMethod -Name Focus -Value {}
$script:txtPerfilDesc = [pscustomobject]@{ Text='' }
$script:txtPerfilArgs = [pscustomobject]@{ Text='' }
$script:lblPerfilEstado = [pscustomobject]@{ Text='' }

Check 'Perfiles: archivo ausente devuelve lista vacia' { @(Get-Perfiles).Count -eq 0 }
Check 'Perfiles: crear y leer conserva nombre, descripcion y argumentos' {
    $p = Save-Perfil -Id '' -Nombre 'Motorola G20 peliculas' -Descripcion 'WiFi estable' -Argumentos '--video-bit-rate 4M --max-size 1280 --max-fps 30 --no-audio'
    $all = @(Get-Perfiles)
    ($all.Count -eq 1) -and ($all[0].Id -eq $p.Id) -and ($all[0].Nombre -eq 'Motorola G20 peliculas') -and ($all[0].Descripcion -eq 'WiFi estable')
}
Check 'Perfiles: editar mantiene Id y no duplica' {
    $p = @(Get-Perfiles)[0]
    $q = Save-Perfil -Id $p.Id -Nombre 'Motorola G20 estable' -Descripcion 'Editado' -Argumentos '--max-size 800 --no-audio'
    $all = @(Get-Perfiles)
    ($all.Count -eq 1) -and ($q.Id -eq $p.Id) -and ($all[0].Nombre -eq 'Motorola G20 estable')
}
Check 'Perfiles: rechaza nombre duplicado en otro Id' {
    try { [void](Save-Perfil -Id '' -Nombre 'motorola g20 estable' -Descripcion '' -Argumentos '--no-audio'); $false }
    catch { $_.Exception.Message -match 'Ya existe' }
}
Check 'Perfiles: segunda escritura deja respaldo .bak' { Test-Path ((Get-PerfilStorePath) + '.bak') }
Check 'Perfiles: tokenizer respeta comillas y espacios en rutas' {
    $t = @(Split-PerfilArgs '--record="C:\Videos\Pelicula noche.mp4" --no-audio')
    ($t.Count -eq 2) -and ($t[0] -eq '--record=C:\Videos\Pelicula noche.mp4') -and ($t[1] -eq '--no-audio')
}
Check 'Perfiles: rechaza ejecutable, serial, titulo y shell' {
    $bad = @('scrcpy.exe --no-audio','--serial=ABC --no-audio','--window-title=OBS','--no-audio & calc','--record=a.mp4; pause')
    $ok = $true
    foreach ($x in $bad) { try { [void](Test-PerfilArgs $x); $ok=$false } catch { } }
    $ok
}
Check 'Perfiles: JSON corrupto no se sobrescribe al intentar guardar' {
    $path = Get-PerfilStorePath
    $badText = '{esto no es json'
    Set-Content -LiteralPath $path -Value $badText -Encoding UTF8
    $readFailed = $false; $writeFailed = $false
    try { [void](Get-Perfiles) } catch { $readFailed = $true }
    try { [void](Save-Perfil -Id '' -Nombre 'Nuevo' -Descripcion '' -Argumentos '--no-audio') } catch { $writeFailed = $true }
    $unchanged = (Get-Content -Raw -LiteralPath $path).Trim() -eq $badText
    $readFailed -and $writeFailed -and $unchanged
}
Check 'Perfiles UI: inicializar, crear, seleccionar y usar reemplaza extra' {
    Remove-Item -LiteralPath (Get-PerfilStorePath) -Force
    Initialize-PerfilesUI
    New-PerfilUI
    $txtPerfilNombre.Text = 'Peliculas WiFi'
    $txtPerfilDesc.Text = 'Solo una descripcion'
    $txtPerfilArgs.Text = '--max-size 1280 --no-audio'
    Save-PerfilUI
    $txtExtra.Text = '--crop=1:2:3:4'
    Use-PerfilUI
    ($lbPerfiles.Items.Count -eq 1) -and ($txtExtra.Text -eq '--max-size 1280 --no-audio') -and ($script:VistaPrevia -eq '--max-size 1280 --no-audio')
}
Check 'Perfiles UI: eliminar exige confirmacion y borra solo el registro' {
    $count = @(Get-Perfiles).Count
    Remove-PerfilUI
    $same = @(Get-Perfiles).Count -eq $count
    Remove-PerfilUI -Confirmed
    $same -and (@(Get-Perfiles).Count -eq 0) -and ($lbPerfiles.Items.Count -eq 0)
}
Check 'Perfiles UI: almacen corrupto se informa sin lanzar excepcion a la GUI' {
    Set-Content -LiteralPath (Get-PerfilStorePath) -Value '{}' -Encoding UTF8
    Initialize-PerfilesUI
    ($script:Perfiles.Count -eq 0) -and ($lblPerfilEstado.Text -match 'Almacen no disponible')
}
Check 'Perfiles: eliminar perfil inexistente falla' {
    try { Remove-Perfil -Id 'no-existe'; $false } catch { $true }
}

Check 'Camara: perfil con camera-size tambien excluye max-size de la GUI' {
    Reset-Fakes
    $script:txtExtra.Text = '--video-source=camera --camera-size=1280x720 --camera-fps=30'
    $a = Get-ScrcpyArgs
    ($a -match '--camera-size=1280x720') -and ($a -notmatch '--max-size')
}
Check 'Perfiles: rechaza camera-size junto a max-size dentro del perfil' {
    try { [void](Test-PerfilArgs '--camera-size=1280x720 --max-size 1280'); $false }
    catch { $_.Exception.Message -match 'No combines' }
}

# --- Conservacion de API y datos tras evolucionar (AST) ---
function Get-AssignText($ast, [string]$name) {
    $a = $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.AssignmentStatementAst] -and $args[0].Left.Extent.Text -eq $name }, $true) | Select-Object -First 1
    if ($a) { return $a.Extent.Text } else { return '' }
}
$origPath = Join-Path $Root 'original/scrcpy_wifi.ps1'
$distPath = Join-Path $Root 'dist/scrcpy_wifi.ps1'
if ((Test-Path $origPath) -and (Test-Path $distPath)) {
    $astO = [System.Management.Automation.Language.Parser]::ParseFile($origPath, [ref]$null, [ref]$null)
    $astD = [System.Management.Automation.Language.Parser]::ParseFile($distPath, [ref]$null, [ref]$null)
    $fnO = @{}; $fnD = @{}
    foreach ($f in $astO.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) { $fnO[$f.Name] = $f.Extent.Text }
    foreach ($f in $astD.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) { $fnD[$f.Name] = $f.Extent.Text }

    Check 'Equivalencia: todas las funciones del original siguen presentes' {
        @($fnO.Keys | Where-Object { -not $fnD.ContainsKey($_) }).Count -eq 0
    }
    Check 'Equivalencia: datos $opts identicos al original' {
        (Get-AssignText $astO '$opts') -eq (Get-AssignText $astD '$opts')
    }
    Check 'Equivalencia: datos $ayudaSrc identicos al original' {
        (Get-AssignText $astO '$ayudaSrc') -eq (Get-AssignText $astD '$ayudaSrc')
    }
    Check 'Dist: las 2 llamadas a Conectar-Lista pasan el callback Set-Estado' {
        $t = Get-Content -Raw $distPath
        ([regex]::Matches($t, 'Conectar-Lista [^\r\n]*Set-Estado')).Count -eq 2
    }
    Check 'Dist: el handler Lanzar delega en Start-ScrcpySel' {
        (Get-Content -Raw $distPath) -match 'Start-ScrcpySel \$sel'
    }
} else {
    Write-Host 'AVISO: no se encontro original/ o dist/; se omiten las pruebas de equivalencia.' -ForegroundColor Yellow
}

Remove-Item $script:ToolLog, $script:IniFile -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $script:ScriptDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host ''
Write-Host ("Resultado: " + ($script:Total - $script:Fallos) + "/" + $script:Total + " pruebas OK")
if ($script:Fallos -gt 0) { exit 1 } else { exit 0 }
