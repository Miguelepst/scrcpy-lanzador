# lib-pruebas.ps1 - Base comun de las pruebas: Check, entorno simulado, mocks y controles falsos.
# Parte de tests/pruebas.ps1: se carga con dot-source, no se ejecuta sola.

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
. (Join-Path $Root 'src/36-temas-datos.ps1')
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
    $script:cbTema = New-FakeCombo @('Claro','Oscuro','Oscuro comodo') 0
    $script:txtExtra = [pscustomobject]@{ Text = '' }
    $script:chkAuto = New-FakeChk $true
    $script:chkLog  = New-FakeChk $true
}
Reset-Fakes
