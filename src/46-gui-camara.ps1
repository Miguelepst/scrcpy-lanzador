# ============================================================
# Modulo 46 - GUI: pestana Camara (solo layout)
# Crea $gbCam y los combos $cbVid, $cbCamId, $cbCamSize, $cbCamFps.
# Fuente de video: idx 0 = pantalla (no emite flag), idx 1 = camara.
# Los parametros de camara solo se emiten con fuente=camara (regla en 50).
# Tooltips via $tt; el panel de ayuda de esta pestana es estatico.
# ============================================================

$gbCam = New-Object System.Windows.Forms.GroupBox
$gbCam.Text = 'Camara del celular como webcam (scrcpy 2.2 o superior, Android 12 o superior)'
$gbCam.Location = New-Object System.Drawing.Point(8, 6)
$gbCam.Size = New-Object System.Drawing.Size(660, 400)
$tp3.Controls.Add($gbCam)
Set-DoubleBuffer $gbCam

$gbCam.Controls.Add((New-Label 'Fuente de video:' 12 25 110 22))
$cbVid = New-Combo @('Pantalla (por defecto)','Camara') 0 125 22 180
$gbCam.Controls.Add($cbVid)
$tt.SetToolTip($cbVid, 'Pantalla = comportamiento normal (--video-source=display implicito). Camara = --video-source=camera: usa la camara del celular como webcam, ideal para OBS.')

$gbCam.Controls.Add((New-Label 'Camara (id):' 12 60 110 22))
$cbCamId = New-Combo @('Por defecto','0','1') 0 125 57 180
$gbCam.Controls.Add($cbCamId)
$tt.SetToolTip($cbCamId, '--camera-id: habitualmente 0 = trasera y 1 = frontal, pero los IDs dependen del celular. Consultalos con scrcpy -s ID --list-cameras. Por defecto se omite el flag.')

$gbCam.Controls.Add((New-Label 'Resolucion:' 12 95 110 22))
$cbCamSize = New-Combo @('Por defecto','640x480','1280x720','1920x1080') 0 125 92 180
$gbCam.Controls.Add($cbCamSize)
$tt.SetToolTip($cbCamSize, '--camera-size: empieza con 1280x720; si va fluido prueba 1920x1080. No todas las camaras aceptan todas las resoluciones. Al elegir una, se omite --max-size porque scrcpy no permite combinarlos.')

$gbCam.Controls.Add((New-Label 'FPS de camara:' 12 130 110 22))
$cbCamFps = New-Combo @('Por defecto','30','60') 0 125 127 180
$gbCam.Controls.Add($cbCamFps)
$tt.SetToolTip($cbCamFps, '--camera-fps: cuadros por segundo de la camara. 30 es lo habitual para webcam.')

$lblAyudaCam = New-Label 'Uso tipico (webcam para OBS): Fuente=Camara, id=1 (frontal), 1280x720, 30 fps. En la pestana Opciones marca "Sin audio" y "Solo ver (sin controlar)" si el audio lo maneja otra herramienta (p. ej. scrcpy-mic.vbs). Los parametros de camara solo se aplican cuando Fuente=Camara; con Fuente=Pantalla el lanzador funciona exactamente igual que antes.' 12 170 636 110
$lblAyudaCam.BorderStyle = 'FixedSingle'
$lblAyudaCam.BackColor = [System.Drawing.Color]::FromArgb(255,252,230)
$lblAyudaCam.Padding = New-Object System.Windows.Forms.Padding(4)
$gbCam.Controls.Add($lblAyudaCam)
