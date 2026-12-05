# ============================================================
# Modulo 40 - GUI: ventana principal (solo layout)
# Crea $tt, $lblAyuda, selector $cbTema, $form, $lblEstado, $tabs, $tp1, $tp2, lista de
# dispositivos ($lv, botones, $chkAuto), reporte ($txtReporte), caja de
# comando ($txtCmd) y botones principales. Sin logica: eventos en 70.
# ============================================================
$tt = New-Object System.Windows.Forms.ToolTip
$tt.AutoPopDelay = 25000
$tt.InitialDelay = 400
$tt.ReshowDelay = 200

$lblAyuda = New-Label 'Pasa el mouse sobre una opcion para ver su explicacion.' 12 334 636 54
$lblAyuda.BorderStyle = 'FixedSingle'
$lblAyuda.BackColor = Get-ColorTema 'Ayuda'
$lblAyuda.Padding = New-Object System.Windows.Forms.Padding(4)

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
$menuEstado = New-Object System.Windows.Forms.ContextMenuStrip
[void]$menuEstado.Items.Add('Copiar texto')
$lblEstado.ContextMenuStrip = $menuEstado
$form.Controls.Add($lblEstado)

# --- Pestanas ---
$tabs = New-Object System.Windows.Forms.TabControl
$tabs.Location = New-Object System.Drawing.Point(10, 48)
$tabs.Size = New-Object System.Drawing.Size(690, 478)
$tp1 = New-Object System.Windows.Forms.TabPage
$tp1.Text = 'Dispositivos y reporte'
$tp2 = New-Object System.Windows.Forms.TabPage
$tp2.Text = 'Opciones de scrcpy'
$tp3 = New-Object System.Windows.Forms.TabPage
$tp3.Text = 'Camara'
$tp4 = New-Object System.Windows.Forms.TabPage
$tp4.Text = 'Perfiles'
[void]$tabs.TabPages.Add($tp1)
[void]$tabs.TabPages.Add($tp2)
[void]$tabs.TabPages.Add($tp3)
[void]$tabs.TabPages.Add($tp4)
$form.Controls.Add($tabs)
Set-DoubleBuffer $tp1
Set-DoubleBuffer $tp2
Set-DoubleBuffer $tp3
Set-DoubleBuffer $tp4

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
$txtReporte.BackColor = Get-ColorTema 'Panel'
$txtReporte.Font = New-Object System.Drawing.Font('Consolas', 9)
$txtReporte.Location = New-Object System.Drawing.Point(10, 20)
$txtReporte.Size = New-Object System.Drawing.Size(640, 185)
$txtReporte.Text = 'Trabajando...'
$gbRep.Controls.Add($txtReporte)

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
$btnLanzar = New-Button 'Lanzar scrcpy (seleccionados)' 15 594 200 40
$btnLanzar.Font = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
$btnLanzar.Enabled = $false
$form.Controls.Add($btnLanzar)

$btnCopiar = New-Button 'Copiar comando' 225 594 110 40
$form.Controls.Add($btnCopiar)

$btnLogs = New-Button 'Abrir carpeta de logs' 345 594 130 40
$form.Controls.Add($btnLogs)

$btnCerrar = New-Button 'Cerrar' 605 594 90 40
$form.Controls.Add($btnCerrar)

# Selector de tema (fila inferior, visible en todas las pestanas). Handler en 70; colores en 53.
$cbTema = New-Combo (Get-TemaNombres) 0 485 601 113
$form.Controls.Add($cbTema)
