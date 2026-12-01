# ============================================================
# Modulo 45 - GUI: pestana de opciones (solo layout)
# Crea $gbOpc, los checkboxes $chk a partir de $opts, combos ($cbBit,
# $cbSize, $cbFps, $cbSrc, $cbBuf, $cbLog), $chkLog, $txtExtra.
# Layout: 8 checkboxes por columna (fila = i % 8, columna = floor(i/8)).
# ============================================================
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
