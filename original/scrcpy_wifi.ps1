# scrcpy_wifi.ps1  (multi-dispositivo, audio, logs)
# - Lista todos los celulares que adb ve (USB y WiFi).
# - Conecta por WiFi los celulares USB, desconecta los que ya no quieras.
# - Muestra un reporte por celular y lanza scrcpy en uno o varios a la vez.
# - Guarda logs en la carpeta "logs" (uno por lanzamiento de scrcpy + un registro de la herramienta).
# Poner en la carpeta de scrcpy (donde estan adb.exe y scrcpy.exe) y abrir con scrcpy_wifi.bat
# Nota: solo caracteres ASCII a proposito, para que funcione en cualquier equipo.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# Errores no controlados: se guardan en el log en vez de mostrar el cuadro de .NET
try {
    [System.Windows.Forms.Application]::SetUnhandledExceptionMode([System.Windows.Forms.UnhandledExceptionMode]::CatchException)
    [System.Windows.Forms.Application]::add_ThreadException({
        param($s, $e)
        try { Write-Log ('EXCEPCION: ' + $e.Exception.ToString()) } catch { }
        try { Set-Estado ('Error interno: ' + $e.Exception.Message + ' (ver carpeta logs)') 'err' } catch { }
    })
} catch { }

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $ScriptDir
$IniFile = Join-Path $ScriptDir 'scrcpy_wifi.ini'
$LogDir = Join-Path $ScriptDir 'logs'
if (-not (Test-Path $LogDir)) { try { [void](New-Item -ItemType Directory -Path $LogDir) } catch { } }
$ToolLog = Join-Path $LogDir 'scrcpy_wifi_herramienta.log'
try {
    if ((Test-Path $ToolLog) -and ((Get-Item $ToolLog).Length -gt 1MB)) { Move-Item $ToolLog ($ToolLog + '.old') -Force }
} catch { }

$Port = '5555'
$script:Devs = @()
$script:PendNuevos = @()
$script:PendMsgs = @()
$script:Procs = @()
$script:Ocupado = $false
$script:Llenando = $false
$script:Cargando = $false
$script:LvSig = ''
$script:UltEstado = ''
$script:ReporteInicial = $true

if (Test-Path (Join-Path $ScriptDir 'adb.exe')) { $Adb = Join-Path $ScriptDir 'adb.exe' } else { $Adb = 'adb' }
if (Test-Path (Join-Path $ScriptDir 'scrcpy.exe')) { $ScrcpyExe = Join-Path $ScriptDir 'scrcpy.exe' } else { $ScrcpyExe = 'scrcpy' }

# ---------------- Funciones basicas ----------------

function Write-Log([string]$msg) {
    try {
        [System.IO.File]::AppendAllText($ToolLog, ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  ' + $msg + "`r`n"))
    } catch { }
}

function Run-Adb([string[]]$a) {
    $txt = (& $Adb $a 2>&1 | Out-String)
    try {
        $s = ($txt.Trim() -replace '\r?\n', ' | ')
        if ($s.Length -gt 300) { $s = $s.Substring(0, 300) + '...' }
        Write-Log ('adb ' + ($a -join ' ') + ' => ' + $s)
    } catch { }
    return $txt
}

function Get-Rx([string]$text, [string]$pat) {
    $m = [regex]::Match($text, $pat)
    if ($m.Success) { return $m.Groups[1].Value } else { return '' }
}

function Wait-Ms([int]$ms) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $ms) {
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 50
    }
}

function Set-Estado([string]$txt, [string]$tipo) {
    $key = $tipo + '|' + $txt
    if ($script:UltEstado -eq $key) { return }
    $script:UltEstado = $key
    $lblEstado.Text = '  ' + $txt
    switch ($tipo) {
        'ok'   { $lblEstado.BackColor = [System.Drawing.Color]::FromArgb(212,237,218); $lblEstado.ForeColor = [System.Drawing.Color]::FromArgb(20,83,45) }
        'err'  { $lblEstado.BackColor = [System.Drawing.Color]::FromArgb(248,215,218); $lblEstado.ForeColor = [System.Drawing.Color]::FromArgb(127,29,29) }
        default { $lblEstado.BackColor = [System.Drawing.Color]::FromArgb(255,243,205); $lblEstado.ForeColor = [System.Drawing.Color]::FromArgb(122,91,0) }
    }
    [System.Windows.Forms.Application]::DoEvents()
}

function Set-Reporte([string]$t) {
    if ($txtReporte.Text -ne $t) { $txtReporte.Text = $t }
}

function Set-DoubleBuffer($ctl) {
    try {
        $p = $ctl.GetType().GetProperty('DoubleBuffered', [System.Reflection.BindingFlags]'Instance,NonPublic')
        $p.SetValue($ctl, $true, $null)
    } catch { }
}

function New-Label([string]$text, [int]$x, [int]$y, [int]$w, [int]$h) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $text
    $l.Location = New-Object System.Drawing.Point($x, $y)
    $l.Size = New-Object System.Drawing.Size($w, $h)
    return $l
}

function New-Button([string]$text, [int]$x, [int]$y, [int]$w, [int]$h) {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text
    $b.Location = New-Object System.Drawing.Point($x, $y)
    $b.Size = New-Object System.Drawing.Size($w, $h)
    return $b
}

function New-Combo([string[]]$items, [int]$idx, [int]$x, [int]$y, [int]$w) {
    $c = New-Object System.Windows.Forms.ComboBox
    $c.DropDownStyle = 'DropDownList'
    $c.Location = New-Object System.Drawing.Point($x, $y)
    $c.Size = New-Object System.Drawing.Size($w, 24)
    [void]$c.Items.AddRange($items)
    $c.SelectedIndex = $idx
    return $c
}

# ---------------- Ayuda (tooltip + panel de explicacion) ----------------

$tt = New-Object System.Windows.Forms.ToolTip
$tt.AutoPopDelay = 25000
$tt.InitialDelay = 400
$tt.ReshowDelay = 200

$lblAyuda = New-Label 'Pasa el mouse sobre una opcion para ver su explicacion.' 12 334 636 54
$lblAyuda.BorderStyle = 'FixedSingle'
$lblAyuda.BackColor = [System.Drawing.Color]::FromArgb(255,252,230)
$lblAyuda.Padding = New-Object System.Windows.Forms.Padding(4)

function Add-Ayuda($ctl, [string]$txt) {
    $tt.SetToolTip($ctl, $txt)
    $lbl = $lblAyuda
    $h = { $lbl.Text = $txt }.GetNewClosure()
    $ctl.Add_MouseEnter($h)
    $ctl.Add_Enter($h)
}

$ayudaSrc = @{
    'Por defecto'      = 'No se envia --audio-source: scrcpy usa "output" (todo el audio del celular).'
    'output'           = 'Audio de salida completo del celular (lo que suena por altavoz o auriculares). Es el valor por defecto; mientras transmite, el celular queda en silencio.'
    'playback'         = 'Captura el audio que reproducen las apps (Android 13 o superior; algunas apps pueden excluirse). Es la unica fuente que permite --audio-dup (que siga sonando en el celular).'
    'mic'              = 'Microfono del celular con su procesado normal (cancelacion de ruido, ganancia automatica). Sirve para usar el celular como microfono del PC.'
    'mic-unprocessed'  = 'Microfono sin procesar (sin filtros ni ganancia automatica) si el celular lo soporta: sonido mas crudo y fiel. Combinalo con --no-video para usarlo solo como microfono.'
    'voice-performance'= 'Fuente pensada para actuaciones en vivo (karaoke, monitoreo en tiempo real) con baja latencia. Depende del modelo y la version de Android.'
}

# ---------------- Opciones de scrcpy ----------------
# Ctl = requiere control (se ignora con --no-control); Aud = requiere audio (se ignora con --no-audio)

$opts = @(
    @{ Id='k';         Flag='-K';                    Text='Teclado fisico del PC (UHID)';          Def=$false; Ctl=$true;  Aud=$false;
       Help='Simula un teclado fisico USB en el celular (UHID): escribes con el teclado del PC como si estuviera conectado al celular. Funciona tambien por WiFi. Necesita una version reciente de scrcpy.' },
    @{ Id='m';         Flag='-M';                    Text='Mouse fisico del PC (UHID)';            Def=$false; Ctl=$true;  Aud=$false;
       Help='Simula un mouse fisico (UHID): aparece un puntero en el celular y se mueve con el mouse del PC. Necesita una version reciente de scrcpy.' },
    @{ Id='screenoff'; Flag='-S';                    Text='Apagar pantalla del celular';           Def=$false; Ctl=$true;  Aud=$false;
       Help='Apaga la pantalla fisica del celular mientras transmite. Ahorra bateria; el control desde el PC sigue funcionando.' },
    @{ Id='awake';     Flag='-w';                    Text='Mantener celular despierto';            Def=$false; Ctl=$true;  Aud=$false;
       Help='Evita que el celular se bloquee por inactividad mientras scrcpy esta abierto. Solo actua cuando el celular esta enchufado/cargando.' },
    @{ Id='touches';   Flag='-t';                    Text='Mostrar toques en pantalla';            Def=$false; Ctl=$true;  Aud=$false;
       Help='Muestra en el celular un punto donde se toca la pantalla (util para tutoriales y grabaciones).' },
    @{ Id='ontop';     Flag='--always-on-top';       Text='Ventana siempre encima';                Def=$false; Ctl=$false; Aud=$false;
       Help='Mantiene la ventana de scrcpy por encima de las demas ventanas.' },
    @{ Id='full';      Flag='-f';                    Text='Pantalla completa';                     Def=$false; Ctl=$false; Aud=$false;
       Help='Abre scrcpy en pantalla completa.' },
    @{ Id='h265';      Flag='--video-codec=h265';    Text='Codec H.265 (menos ancho de banda)';    Def=$false; Ctl=$false; Aud=$false;
       Help='Usa el codec de video H.265: misma calidad con menos ancho de banda, bueno para WiFi. Requiere que el celular lo soporte; si falla, desmarcalo.' },
    @{ Id='poweroff';  Flag='--power-off-on-close';  Text='Apagar pantalla al cerrar';             Def=$false; Ctl=$true;  Aud=$false;
       Help='Apaga la pantalla del celular al cerrar scrcpy.' },
    @{ Id='noss';      Flag='--disable-screensaver'; Text='Evitar protector de pantalla del PC';   Def=$false; Ctl=$false; Aud=$false;
       Help='Evita que Windows active el protector de pantalla o apague el monitor mientras scrcpy esta abierto.' },
    @{ Id='nocontrol'; Flag='--no-control';          Text='Solo ver (sin controlar)';              Def=$false; Ctl=$false; Aud=$false;
       Help='Sin control del celular: no envia teclado, mouse ni toques. Menos carga y sin riesgo de tocar algo sin querer. Con esta opcion se ignoran -K, -M, -S, -w, -t y apagar al cerrar.' },
    @{ Id='novideo';   Flag='--no-video';            Text='Sin video (no abre ventana)';           Def=$false; Ctl=$false; Aud=$false;
       Help='Sin imagen: no abre ventana ni transmite video. Ideal para usar solo el audio (por ejemplo el microfono del celular como microfono del PC). Ahorra mucho ancho de banda y CPU.' },
    @{ Id='noaudio';   Flag='--no-audio';            Text='Sin audio (evita lios con Voicemeeter)'; Def=$true; Ctl=$false; Aud=$false;
       Help='No transmite audio. Viene marcado por defecto para evitar conflictos con Voicemeeter. Si eliges una fuente, codec o buffer de audio, se desmarca solo.' },
    @{ Id='audiodup';  Flag='--audio-dup';           Text='Duplicar audio (suena tambien en el celular)'; Def=$false; Ctl=$false; Aud=$true;
       Help='Duplica el audio: suena en el PC y tambien sigue sonando en el celular (por defecto el celular queda en silencio). Solo funciona con la fuente "playback" (Android 13 o superior); al marcarlo se elige playback automaticamente.' },
    @{ Id='acodec';    Flag='--audio-codec=raw';     Text='Audio sin compresion (menor latencia)'; Def=$false; Ctl=$false; Aud=$true;
       Help='Audio sin compresion (PCM crudo): menor latencia y mejor calidad, a cambio de mas ancho de banda (unos 1.5 Mbps, sin problema por WiFi 5 GHz).' }
)

# ---------------- Ventana ----------------

$wa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$altoForm = [math]::Min(660, $wa.Height - 70)

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Scrcpy WiFi'
$form.ClientSize = New-Object System.Drawing.Size(710, $altoForm)
$form.AutoScroll = $true
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)
Set-DoubleBuffer $form

$lblEstado = New-Label '  Buscando dispositivos...' 15 10 680 32
$lblEstado.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
$lblEstado.TextAlign = 'MiddleLeft'
$form.Controls.Add($lblEstado)

# --- Pestanas ---
$tabs = New-Object System.Windows.Forms.TabControl
$tabs.Location = New-Object System.Drawing.Point(10, 48)
$tabs.Size = New-Object System.Drawing.Size(690, 478)
$tp1 = New-Object System.Windows.Forms.TabPage
$tp1.Text = 'Dispositivos y reporte'
$tp2 = New-Object System.Windows.Forms.TabPage
$tp2.Text = 'Opciones de scrcpy'
[void]$tabs.TabPages.Add($tp1)
[void]$tabs.TabPages.Add($tp2)
$form.Controls.Add($tabs)
Set-DoubleBuffer $tp1
Set-DoubleBuffer $tp2

# --- Dispositivos ---
$gbDev = New-Object System.Windows.Forms.GroupBox
$gbDev.Text = 'Dispositivos (selecciona uno o varios)'
$gbDev.Location = New-Object System.Drawing.Point(8, 6)
$gbDev.Size = New-Object System.Drawing.Size(660, 208)
$tp1.Controls.Add($gbDev)
Set-DoubleBuffer $gbDev

$lv = New-Object System.Windows.Forms.ListView
$lv.View = 'Details'
$lv.FullRowSelect = $true
$lv.MultiSelect = $true
$lv.HideSelection = $false
$lv.GridLines = $true
$lv.Location = New-Object System.Drawing.Point(10, 20)
$lv.Size = New-Object System.Drawing.Size(640, 112)
[void]$lv.Columns.Add('Tipo', 55)
[void]$lv.Columns.Add('ID', 175)
[void]$lv.Columns.Add('Modelo', 150)
[void]$lv.Columns.Add('Serie', 135)
[void]$lv.Columns.Add('Estado', 105)
$gbDev.Controls.Add($lv)
Set-DoubleBuffer $lv

$btnRef  = New-Button 'Actualizar lista' 10 138 150 30
$btnWifi = New-Button 'Conectar por WiFi (USB)' 166 138 190 30
$btnDesc = New-Button 'Desconectar WiFi' 362 138 160 30
$btnRep  = New-Button 'Ver reporte' 528 138 122 30
$gbDev.Controls.Add($btnRef)
$gbDev.Controls.Add($btnWifi)
$gbDev.Controls.Add($btnDesc)
$gbDev.Controls.Add($btnRep)

$chkAuto = New-Object System.Windows.Forms.CheckBox
$chkAuto.Text = 'Conectar por WiFi automaticamente los celulares USB nuevos (al abrir y al actualizar)'
$chkAuto.Checked = $true
$chkAuto.Location = New-Object System.Drawing.Point(10, 176)
$chkAuto.Size = New-Object System.Drawing.Size(640, 22)
$gbDev.Controls.Add($chkAuto)

# --- Reporte ---
$gbRep = New-Object System.Windows.Forms.GroupBox
$gbRep.Text = 'Reporte de conexion'
$gbRep.Location = New-Object System.Drawing.Point(8, 220)
$gbRep.Size = New-Object System.Drawing.Size(660, 215)
$tp1.Controls.Add($gbRep)
Set-DoubleBuffer $gbRep

$txtReporte = New-Object System.Windows.Forms.TextBox
$txtReporte.Multiline = $true
$txtReporte.ReadOnly = $true
$txtReporte.ScrollBars = 'Vertical'
$txtReporte.BackColor = [System.Drawing.Color]::White
$txtReporte.Font = New-Object System.Drawing.Font('Consolas', 9)
$txtReporte.Location = New-Object System.Drawing.Point(10, 20)
$txtReporte.Size = New-Object System.Drawing.Size(640, 185)
$txtReporte.Text = 'Trabajando...'
$gbRep.Controls.Add($txtReporte)

# --- Opciones ---
$gbOpc = New-Object System.Windows.Forms.GroupBox
$gbOpc.Text = 'Opciones (se aplican a todos los celulares que lances)'
$gbOpc.Location = New-Object System.Drawing.Point(8, 6)
$gbOpc.Size = New-Object System.Drawing.Size(660, 396)
$tp2.Controls.Add($gbOpc)
Set-DoubleBuffer $gbOpc

$chk = @{}
for ($i = 0; $i -lt $opts.Count; $i++) {
    $o = $opts[$i]
    $c = New-Object System.Windows.Forms.CheckBox
    $c.Text = $o.Flag + '  -  ' + $o.Text
    $c.Checked = $o.Def
    $col = [math]::Floor($i / 8)
    $row = $i % 8
    $c.Location = New-Object System.Drawing.Point((12 + $col * 322), (20 + $row * 23))
    $c.Size = New-Object System.Drawing.Size(316, 22)
    $gbOpc.Controls.Add($c)
    $chk[$o.Id] = $c
    Add-Ayuda $c $o.Help
}

# Fila video
$gbOpc.Controls.Add((New-Label 'Bitrate:' 12 215 55 22))
$cbBit = New-Combo @('Por defecto','2M','4M','6M','8M','12M','16M') 3 68 212 95
$gbOpc.Controls.Add($cbBit)
Add-Ayuda $cbBit 'Bitrate de video: mas alto = mejor imagen pero mas consumo de red. Si ves pixelado, sube; si hay retraso o cortes, baja (4M a 6M suele ir bien por WiFi).'

$gbOpc.Controls.Add((New-Label 'Tamano max:' 180 215 80 22))
$cbSize = New-Combo @('Sin limite','800','1024','1280','1600','1920') 3 262 212 95
$gbOpc.Controls.Add($cbSize)
Add-Ayuda $cbSize 'Tamano maximo (ancho o alto) del video en pixeles. Menos pixeles = menos carga y menos lag.'

$gbOpc.Controls.Add((New-Label 'FPS max:' 375 215 60 22))
$cbFps = New-Combo @('Sin limite','30','60') 0 438 212 95
$gbOpc.Controls.Add($cbFps)
Add-Ayuda $cbFps 'Limita los cuadros por segundo. 30 reduce la carga; 60 da mas fluidez.'

# Fila audio
$gbOpc.Controls.Add((New-Label 'Fuente de audio:' 12 245 105 22))
$cbSrc = New-Combo @('Por defecto','output','playback','mic','mic-unprocessed','voice-performance') 0 118 242 150
$gbOpc.Controls.Add($cbSrc)
$tt.SetToolTip($cbSrc, 'Elige de donde se toma el audio (--audio-source). Selecciona una opcion y mira la explicacion en el panel de abajo.')

$gbOpc.Controls.Add((New-Label 'Buffer audio (ms):' 290 245 110 22))
$cbBuf = New-Combo @('Por defecto','10','20','30','40','50','80','100','150','200') 0 402 242 95
$gbOpc.Controls.Add($cbBuf)
Add-Ayuda $cbBuf 'Buffer de audio en milisegundos (--audio-buffer). Menos = menor latencia, pero el audio puede cortarse; si se corta, sube a 40-50 o mas. Por defecto scrcpy usa 50.'

# Fila log
$gbOpc.Controls.Add((New-Label 'Nivel de log:' 12 275 85 22))
$cbLog = New-Combo @('Por defecto','verbose','debug','info','warn','error') 0 100 272 120
$gbOpc.Controls.Add($cbLog)
Add-Ayuda $cbLog 'Nivel de detalle de los mensajes de scrcpy (--verbosity): verbose y debug son los mas detallados (para diagnosticar fallos), info es el normal, warn y error solo muestran problemas.'

$chkLog = New-Object System.Windows.Forms.CheckBox
$chkLog.Text = 'Guardar log de scrcpy en archivo (carpeta logs)'
$chkLog.Checked = $true
$chkLog.Location = New-Object System.Drawing.Point(240, 273)
$chkLog.Size = New-Object System.Drawing.Size(400, 22)
$gbOpc.Controls.Add($chkLog)
Add-Ayuda $chkLog 'Guarda todo lo que escribe scrcpy (mensajes y errores) en un archivo dentro de la carpeta logs: uno por celular y por lanzamiento. La herramienta guarda ademas su propio registro en logs\scrcpy_wifi_herramienta.log.'

# Extra
$gbOpc.Controls.Add((New-Label 'Argumentos extra:' 12 305 110 22))
$txtExtra = New-Object System.Windows.Forms.TextBox
$txtExtra.Location = New-Object System.Drawing.Point(125, 302)
$txtExtra.Size = New-Object System.Drawing.Size(520, 24)
$gbOpc.Controls.Add($txtExtra)
Add-Ayuda $txtExtra 'Cualquier otro parametro de scrcpy que quieras agregar, por ejemplo --crop=1080:1920:0:0 o --record=archivo.mp4.'

$gbOpc.Controls.Add($lblAyuda)

# --- Comando ---
$gbCmd = New-Object System.Windows.Forms.GroupBox
$gbCmd.Text = 'Comando resultante (primer celular seleccionado)'
$gbCmd.Location = New-Object System.Drawing.Point(15, 532)
$gbCmd.Size = New-Object System.Drawing.Size(680, 54)
$form.Controls.Add($gbCmd)
Set-DoubleBuffer $gbCmd

$txtCmd = New-Object System.Windows.Forms.TextBox
$txtCmd.ReadOnly = $true
$txtCmd.Font = New-Object System.Drawing.Font('Consolas', 9)
$txtCmd.Location = New-Object System.Drawing.Point(10, 20)
$txtCmd.Size = New-Object System.Drawing.Size(660, 24)
$gbCmd.Controls.Add($txtCmd)

# --- Botones principales ---
$btnLanzar = New-Button 'Lanzar scrcpy (seleccionados)' 15 594 230 40
$btnLanzar.Font = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
$btnLanzar.Enabled = $false
$form.Controls.Add($btnLanzar)

$btnCopiar = New-Button 'Copiar comando' 255 594 140 40
$form.Controls.Add($btnCopiar)

$btnLogs = New-Button 'Abrir carpeta de logs' 405 594 175 40
$form.Controls.Add($btnLogs)

$btnCerrar = New-Button 'Cerrar' 590 594 105 40
$form.Controls.Add($btnCerrar)

# ---------------- Seleccion, comando y ajustes ----------------

function Get-Seleccion {
    $r = @()
    foreach ($it in $lv.SelectedItems) {
        foreach ($d in $script:Devs) {
            if ($d.Id -eq [string]$it.Tag) { $r += $d }
        }
    }
    return $r
}

function Get-ScrcpyArgs {
    $a = ''
    $sinCtl = $chk['nocontrol'].Checked
    $noAudio = $chk['noaudio'].Checked

    foreach ($o in $opts) {
        if ($o.Id -eq 'audiodup') { continue }
        if (-not $chk[$o.Id].Checked) { continue }
        if ($sinCtl -and $o.Ctl) { continue }
        if ($noAudio -and $o.Aud) { continue }
        $a += ' ' + $o.Flag
    }

    if (-not $noAudio) {
        $src = ''
        if ($cbSrc.SelectedIndex -gt 0) { $src = [string]$cbSrc.SelectedItem }
        $dup = $chk['audiodup'].Checked
        if ($dup -and $src -eq '') { $src = 'playback' }
        if ($src -ne '') { $a += ' --audio-source=' + $src }
        if ($dup -and $src -eq 'playback') { $a += ' --audio-dup' }
        if ($cbBuf.SelectedIndex -gt 0) { $a += ' --audio-buffer=' + $cbBuf.SelectedItem }
    }

    if ($cbBit.SelectedIndex -gt 0)  { $a += ' --video-bit-rate ' + $cbBit.SelectedItem }
    if ($cbSize.SelectedIndex -gt 0) { $a += ' --max-size ' + $cbSize.SelectedItem }
    if ($cbFps.SelectedIndex -gt 0)  { $a += ' --max-fps ' + $cbFps.SelectedItem }
    if ($cbLog.SelectedIndex -gt 0)  { $a += ' --verbosity=' + $cbLog.SelectedItem }

    $extra = $txtExtra.Text.Trim()
    if ($extra -ne '') { $a += ' ' + $extra }
    return $a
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

function Audio-Tocado {
    if ($script:Cargando) { return }
    if ($chk['audiodup'].Checked -and $cbSrc.SelectedIndex -eq 0) {
        $ix = $cbSrc.Items.IndexOf('playback')
        if ($ix -ge 0) { $cbSrc.SelectedIndex = $ix }
    }
    $activo = ($cbSrc.SelectedIndex -gt 0) -or ($cbBuf.SelectedIndex -gt 0) -or $chk['audiodup'].Checked -or $chk['acodec'].Checked
    if ($activo -and $chk['noaudio'].Checked) { $chk['noaudio'].Checked = $false }
}

function Ayuda-Src {
    $k = [string]$cbSrc.SelectedItem
    if ($ayudaSrc.ContainsKey($k)) { $lblAyuda.Text = 'Fuente de audio [' + $k + ']: ' + $ayudaSrc[$k] }
}

function Save-Ajustes {
    try {
        $lines = @()
        foreach ($o in $opts) {
            if ($chk[$o.Id].Checked) { $v = '1' } else { $v = '0' }
            $lines += ('chk_' + $o.Id + '=' + $v)
        }
        $lines += ('bitrate=' + $cbBit.SelectedItem)
        $lines += ('size=' + $cbSize.SelectedItem)
        $lines += ('fps=' + $cbFps.SelectedItem)
        $lines += ('asrc=' + $cbSrc.SelectedItem)
        $lines += ('abuf=' + $cbBuf.SelectedItem)
        $lines += ('loglevel=' + $cbLog.SelectedItem)
        $lines += ('extra=' + $txtExtra.Text)
        if ($chkAuto.Checked) { $lines += 'auto=1' } else { $lines += 'auto=0' }
        if ($chkLog.Checked) { $lines += 'log=1' } else { $lines += 'log=0' }
        Set-Content -Path $IniFile -Value $lines -Encoding UTF8
    } catch { Write-Log ('No pude guardar ajustes: ' + $_.Exception.Message) }
}

function Load-Ajustes {
    if (-not (Test-Path $IniFile)) { return }
    $script:Cargando = $true
    try {
        foreach ($l in (Get-Content $IniFile)) {
            $p = $l.IndexOf('=')
            if ($p -lt 1) { continue }
            $k = $l.Substring(0, $p)
            $v = $l.Substring($p + 1)
            if ($k -like 'chk_*') {
                $id = $k.Substring(4)
                if ($chk.ContainsKey($id)) { $chk[$id].Checked = ($v -eq '1') }
            }
            elseif ($k -eq 'bitrate')  { $ix = $cbBit.Items.IndexOf($v);  if ($ix -ge 0) { $cbBit.SelectedIndex = $ix } }
            elseif ($k -eq 'size')     { $ix = $cbSize.Items.IndexOf($v); if ($ix -ge 0) { $cbSize.SelectedIndex = $ix } }
            elseif ($k -eq 'fps')      { $ix = $cbFps.Items.IndexOf($v);  if ($ix -ge 0) { $cbFps.SelectedIndex = $ix } }
            elseif ($k -eq 'asrc')     { $ix = $cbSrc.Items.IndexOf($v);  if ($ix -ge 0) { $cbSrc.SelectedIndex = $ix } }
            elseif ($k -eq 'abuf')     { $ix = $cbBuf.Items.IndexOf($v);  if ($ix -ge 0) { $cbBuf.SelectedIndex = $ix } }
            elseif ($k -eq 'loglevel') { $ix = $cbLog.Items.IndexOf($v);  if ($ix -ge 0) { $cbLog.SelectedIndex = $ix } }
            elseif ($k -eq 'extra')    { $txtExtra.Text = $v }
            elseif ($k -eq 'auto')     { $chkAuto.Checked = ($v -eq '1') }
            elseif ($k -eq 'log')      { $chkLog.Checked = ($v -eq '1') }
        }
    } catch { Write-Log ('No pude cargar ajustes: ' + $_.Exception.Message) }
    finally { $script:Cargando = $false }
}

# ---------------- Dispositivos ----------------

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

function Conectar-Lista($usb, $all) {
    $nuevos = @()
    $msgs = @()
    foreach ($d in $usb) {
        $twin = Get-Twin $d $all
        if ($twin) {
            $msgs += ($d.Modelo + ': ya estaba conectado por WiFi (' + $twin.Id + ')')
            $nuevos += $twin.Id
            continue
        }
        Set-Estado ('Conectando por WiFi: ' + $d.Modelo + '...') 'warn'
        $r = Conectar-Wifi $d
        $msgs += $r.Msg
        if ($r.Ok) { $nuevos += $r.Dest }
    }
    return @{ Nuevos = $nuevos; Msgs = $msgs }
}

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
                $r = Conectar-Lista $usb $devs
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

# ---------------- Vigilancia de procesos scrcpy ----------------

function Check-Procs {
    if ($script:Procs.Count -eq 0) { return }
    $quedan = @()
    foreach ($p in $script:Procs) {
        $ended = $false
        try { $ended = $p.Proc.HasExited } catch { $ended = $true }
        if (-not $ended) { $quedan += $p; continue }
        $code = 0
        try { $code = $p.Proc.ExitCode } catch { }
        Write-Log ('scrcpy cerrado: ' + $p.Name + ' codigo=' + $code + ' log=' + $p.Log)
        if ($code -ne 0) {
            $tail = ''
            if ($p.Log -ne '' -and (Test-Path $p.Log)) {
                try { $tail = (Get-Content $p.Log -Tail 8 -Encoding UTF8) -join "`r`n" } catch { }
            }
            $txtReporte.AppendText("`r`n" + 'scrcpy se cerro con error (codigo ' + $code + ') en ' + $p.Name + '.' + "`r`n" + $tail + "`r`n")
            if ($p.Log -ne '') { $txtReporte.AppendText('Log completo: ' + $p.Log + "`r`n") }
            Set-Estado ('scrcpy termino con error en ' + $p.Name + ' (ver reporte y logs)') 'err'
        } else {
            $txtReporte.AppendText("`r`n" + 'scrcpy cerrado: ' + $p.Name + "`r`n")
        }
    }
    $script:Procs = $quedan
}

# ---------------- Eventos ----------------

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
$txtExtra.Add_TextChanged({ Update-Cmd })
$lv.Add_SelectedIndexChanged({ if (-not $script:Llenando) { Update-Botones; Update-Cmd } })

$btnRef.Add_Click({ Refresh-Lista ([bool]$chkAuto.Checked) })

$btnWifi.Add_Click({
    if ($script:Ocupado) { return }
    $sel = @(Get-Seleccion) | Where-Object { $_.Tipo -eq 'USB' -and $_.Estado -eq 'device' }
    if (@($sel).Count -eq 0) { return }
    Disable-Acciones
    $r = Conectar-Lista @($sel) $script:Devs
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
    Save-Ajustes
    $argsStr = Get-ScrcpyArgs
    foreach ($d in $sel) {
        $titulo = (($d.Modelo + ' - ' + $d.Id) -replace '[^A-Za-z0-9 ._:-]', '')
        $cmdBase = 'scrcpy -s ' + $d.Id + $argsStr + ' --window-title "' + $titulo + '"'
        $logFile = ''
        try {
            if ($chkLog.Checked) {
                $idSafe = ($d.Id -replace '[^A-Za-z0-9._-]', '_')
                $logFile = Join-Path $LogDir ('scrcpy_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '_' + $idSafe + '.log')
                $hdr = '=== scrcpy ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ===' + "`r`n" + `
                       'Celular: ' + $d.Modelo + ' | ID: ' + $d.Id + ' | Serie: ' + $d.Serie + "`r`n" + `
                       'Comando: ' + $cmdBase + "`r`n" + `
                       '--- salida de scrcpy ---' + "`r`n"
                [System.IO.File]::WriteAllText($logFile, $hdr, (New-Object System.Text.UTF8Encoding($false)))
                $cmdline = '/c ' + $cmdBase + ' >> "' + $logFile + '" 2>&1'
                $pr = Start-Process -FilePath 'cmd.exe' -ArgumentList $cmdline -WorkingDirectory $ScriptDir -PassThru -WindowStyle Hidden
            } else {
                $cmdline = '/c ' + $cmdBase + ' || pause'
                $pr = Start-Process -FilePath 'cmd.exe' -ArgumentList $cmdline -WorkingDirectory $ScriptDir -PassThru
            }
            Write-Log ('Lanzado: ' + $cmdline)
            $script:Procs += @{ Proc = $pr; Log = $logFile; Name = ($d.Modelo + ' ' + $d.Id) }
        } catch {
            Write-Log ('Error al lanzar scrcpy en ' + $d.Id + ': ' + $_.Exception.Message)
            Set-Estado ('No pude lanzar scrcpy: ' + $_.Exception.Message) 'err'
        }
        Wait-Ms 800
    }
    Set-Estado ('scrcpy lanzado en ' + @($sel).Count + ' celular(es)') 'ok'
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

$btnCerrar.Add_Click({ $form.Close() })

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 2000
$timer.Add_Tick({ Check-Procs })

$form.Add_Shown({
    Refresh-Lista ([bool]$chkAuto.Checked)
    $timer.Start()
})

# ---------------- Arranque ----------------

try {
    $ver = ''
    try { $ver = [string](& $ScrcpyExe --version 2>&1 | Select-Object -First 1) } catch { $ver = 'no se pudo ejecutar scrcpy' }
    Write-Log ('=== Inicio === scrcpy: ' + $ver + ' | adb: ' + $Adb)

    Load-Ajustes
    Update-Cmd
    Set-Estado 'Buscando dispositivos...' 'warn'
    [void]$form.ShowDialog()
    $timer.Stop()
    Write-Log '=== Cierre ==='
}
catch {
    Write-Log ('ERROR FATAL: ' + $_.Exception.ToString())
    [System.Windows.Forms.MessageBox]::Show(('Error: ' + $_.Exception.Message + "`r`nVer carpeta logs."), 'Scrcpy WiFi') | Out-Null
}
